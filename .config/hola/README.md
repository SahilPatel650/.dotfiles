# hola provision.rb — interface notes

Findings from reading the `hola` source (`~/code/hola`), for writing/maintaining
`provision.rb` in this directory.

## How it fits together

- `hola` is a single Zig binary with an embedded mruby interpreter.
- `hola apply` runs Brewfile + mise.toml + dotfile symlinks (the "90% case").
- `hola provision <file>` evaluates a Ruby DSL script (this `provision.rb`) that
  declares "resources". Each resource type is backed by a Zig `apply()` that
  makes it idempotent (only writes/restarts when something actually differs).
- `hola provision -h` prints a short built-in cheatsheet of the DSL.

## How the DSL is implemented (and how to (re)discover it yourself)

Every resource lives in `src/resources/` as a pair:
- `<name>.zig` — does the actual work (file IO / CFPreferences / process spawn).
- `<name>_resource.rb` — a Ruby prelude (embedded into the binary via
  `@embedFile`) defining a class + a top-level DSL method, e.g.
  `def macos_dock(&block); MacosDockResource.new(&block); end`.

To find what properties a resource supports, read its `*_resource.rb` file —
every `def foo(value)` method on the resource class is a DSL keyword usable
inside that resource's `do ... end` block. The `initialize` method's default
`@ivar = ...` assignments show the default value if you omit a property.

```
ls src/resources/*_resource.rb                  # list all resource types
grep -n '^  def ' src/resources/macos_dock_resource.rb   # list its DSL keys
cat provision.example.rb                        # repo root: worked examples
```

The corresponding `.zig` file is the source of truth for *behavior* (what
"idempotent" means for that resource, what gets restarted, edge cases).

## Common properties (every resource)

Defined once in `src/base_resource.zig`, mixed into every resource type:

- `only_if(command_string)` / `only_if { block }` — must be truthy to run.
- `not_if(command_string)` / `not_if { block }` — must be falsy to run.
- `ignore_failure(bool)`
- `notifies(:action, "resource_type[name]", :delayed | :immediate)`
- `subscribes(:action, "resource_type[name]", :delayed | :immediate)`

String guards run via `/bin/sh -c`, with a 300s hard timeout that escalates
SIGTERM → SIGKILL on the process group.

## Full resource catalog (top-level DSL methods)

`file`, `directory`, `link`, `template`, `remote_file`, `execute`, `package`,
`homebrew_package`, `apt_package`, `apt_repository`, `apt_update`,
`systemd_unit`, `route`, `mount`, `group`, `user`, `git`, `extract`,
`file_edit`, `aws_kms`, `ruby_block`, `macos_dock`, `macos_defaults`.

## macos_dock — exact interface

From `src/resources/macos_dock_resource.rb` / `macos_dock.zig`:

```ruby
macos_dock do
  apps [...]          # array of .app paths; sets Dock's persistent-apps order
  tilesize 50          # Integer
  orientation "bottom"  # "left" | "bottom" | "right"
  autohide true         # Boolean — dock auto-hide on/off
  magnification true    # Boolean
  largesize 40          # Integer — magnified icon size
end
```

**Confirmed bug:** `macos_dock` crashes with `nil cannot be converted to
Integer (TypeError)` if you don't explicitly set `tilesize` and `largesize`.
Its mruby arg format string (`"A|iSooioooAA"`) uses `i` (Integer) for those
two slots, which can't accept nil — unlike `autohide`/`magnification`, which
correctly use `o` (object) to preserve the nil/tri-state (there's even a code
comment in `macos_dock.zig` about this exact fix for `autohide`/
`magnification`, issue #12, that apparently didn't get applied to
`tilesize`/`largesize` too). Passing a placeholder tilesize to work around it
isn't free either — it pins the dock icon size, which `applyConfigure` will
then always try to enforce (since there's normally no explicit
`com.apple.dock tilesize` key at all — the OS computes it dynamically). For
this reason `provision.rb` in this directory doesn't use `macos_dock` at all;
it does `autohide` via plain `macos_defaults` too, alongside `autohide-delay`/
`show-recents`. Verified with `hola provision` — first run applies all 4
resources, second run reports 0 updated / 4 skipped (up to date /
`not_if`), confirming idempotency.

**No `autohide_delay` and no `show_recents`/`show-recents` property exists on
`macos_dock`.** Its Zig backend only ever touches these keys in
`com.apple.dock`: `tilesize`, `orientation`, `autohide`, `magnification`,
`largesize`, `persistent-apps`. Anything else (autohide delay, recent/suggested
apps, minimize effect, etc.) has to go through the generic `macos_defaults`
resource against the same `com.apple.dock` domain — e.g.:

```ruby
macos_defaults 'dock autohide delay' do
  domain 'com.apple.dock'
  key 'autohide-delay'
  value 0.0
  type 'float'
end

macos_defaults 'dock hide recent apps' do
  domain 'com.apple.dock'
  key 'show-recents'
  value false
end
```

`macos_defaults` on domain `com.apple.dock` auto-`killall Dock` after a write
that changes something (see `restartApplicationIfNeeded` in
`macos_defaults.zig`), same as `macos_dock` itself does.

## macos_defaults — exact interface

```ruby
macos_defaults 'unique description' do   # name is just a label, not the key
  domain 'com.apple.finder'   # OR: global true  (-> NSGlobalDomain)
  key 'AppleShowAllExtensions'
  value true                   # type is auto-detected from the Ruby value
  # type 'boolean'             # optional override: string/integer/boolean/float/array/dict
  # action :write               # :write (default) | :delete
end
```

Required: `key`, and either `domain` or `global true` (raises otherwise).

**Important limitation found while reading `macos_defaults.zig` /
`cfprefs_wrapper.c`: writes always go through `CFPreferencesSetAppValue`
(current user, *AnyHost*) — there is no DSL option corresponding to
`defaults -currentHost write ...` (the ByHost domain).** This matters for the
"remove Spotlight from the menu bar" ask: the traditional recipe for that is

```
defaults -currentHost write com.apple.Spotlight MenuItemHidden -bool true
```

which is a **ByHost** write. `macos_defaults` can't express `-currentHost`, so
setting `domain 'com.apple.Spotlight', key 'MenuItemHidden'` writes to the
wrong host-scope and is not guaranteed to take effect. Also, on current macOS
(Ventura+), menu bar/Control Center item visibility is generally driven by
`com.apple.controlcenter` (per-item `NSStatusItem Visible Item-*` keys) rather
than `com.apple.Spotlight` at all — I have not verified the exact domain/key
for the OS version this Mac is running.

Auto-restart on write only fires for three known domains, matched by exact
string in `restartApplicationIfNeeded`:
- `com.apple.finder` → `killall Finder`
- `com.apple.dock` → `killall Dock`
- `com.apple.systemuiserver` → `killall SystemUIServer`

Any other domain (including `com.apple.Spotlight`, see below) will **not**
auto-restart anything — you'd need your own `execute`/`ruby_block` step.

### notifies / subscribes are not actually wired up yet

While building the `execute` restart step below, I traced `notifies`/
`subscribes` all the way through and found `processNotification` in
`src/provision.zig` (~line 351) is a stub: it looks up the target resource and
calls `display.showNotification(...)` to print a line, then has a `// TODO:
For now, just log. In the future, resources will have an "actions" map...`
comment and does **not** re-run the target resource. So today, `notifies
:run, "execute[restart foo]", :delayed` will print a notification but will
**not** actually execute `execute[restart foo]`. Don't rely on it for
correctness yet — do the restart inline in the same resource (guarded with
`not_if` for idempotency), same pattern as `apt_update_resource.rb` uses.

### Resolved: Spotlight menu bar icon domain/key

Checked empirically on this machine (`sw_vers` → macOS 26.5.1) with
`defaults -currentHost read com.apple.Spotlight`: the key is real and already
set —

```
$ defaults -currentHost read com.apple.Spotlight
{ MenuItemHidden = 1; }
```

So the domain/key is confirmed: `com.apple.Spotlight` → `MenuItemHidden`
(boolean), and it's a **ByHost** (`-currentHost`) preference — confirmed by
`defaults read com.apple.Spotlight` (AnyHost) *not* showing `MenuItemHidden`
at all, only `-currentHost` does. `com.apple.controlcenter`'s
`NSStatusItem VisibleCC *` keys (also present on this machine) are for a
different set of Control Center items (Battery/WiFi/Clock/BentoBox) and don't
control Spotlight.

Since `macos_defaults` can't write ByHost, `provision.rb` handles this with a
plain `execute` resource: shell out to
`defaults -currentHost write com.apple.Spotlight MenuItemHidden -bool true`,
guarded by a `not_if` that reads the same key back, then `killall
SystemUIServer` inline (not via `notifies`, per the caveat above) so it only
restarts when the value actually changed.
