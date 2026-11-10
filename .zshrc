alias dc='docker compose'
alias cat='bat'
alias wol="wakeonlan a8:a1:59:b3:1b:33"
alias tailscale="/Applications/Tailscale.app/Contents/MacOS/Tailscale"
alias tf="terraform"
alias hers="herdr --session"
export RCLONE_PASSWORD_COMMAND='security find-generic-password -a sahil -s rclone-config -w'

fpath=("$HOME/.config/zsh/functions" $fpath)
export PATH="$PATH:$HOME/.local/bin"

### zim
ZIM_HOME=${ZDOTDIR:-${HOME}}/.zim
# Install missing modules and update ${ZIM_HOME}/init.zsh if missing or outdated.
if [[ ! ${ZIM_HOME}/init.zsh -nt ${ZIM_CONFIG_FILE:-${ZDOTDIR:-${HOME}}/.zimrc} ]]; then
  source /opt/homebrew/opt/zimfw/share/zimfw.zsh init
fi
# Initialize modules.
source ${ZIM_HOME}/init.zsh
# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh


### p10k
# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi



### Export variables
export LESS='-RF'
export WORDCHARS='*?_.[]~=&;!#$%^(){}<>'
# and source tools
source <(fzf --zsh)
eval "$(zoxide init zsh --cmd cd)"
eval "$(mise activate zsh)"



### fzf-tab config
# disable sort when completing `git checkout`
zstyle ':completion:*:git-checkout:*' sort false
# set descriptions format to enable group support
# NOTE: don't use escape sequences (like '%F{red}%d%f') here, fzf-tab will ignore them
zstyle ':completion:*:descriptions' format '[%d]'
# set list-colors to enable filename colorizing
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
# force zsh not to show completion menu, which allows fzf-tab to capture the unambiguous prefix
zstyle ':completion:*' menu no
# preview directory's content with eza when completing cd
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always $realpath'
# custom fzf flags
# NOTE: fzf-tab does not follow FZF_DEFAULT_OPTS by default
zstyle ':fzf-tab:*' fzf-flags --color=fg:1,fg+:2 --bind=tab:accept
# To make fzf-tab follow FZF_DEFAULT_OPTS.
# NOTE: This may lead to unexpected behavior since some flags break this plugin. See Aloxaf/fzf-tab#455.
zstyle ':fzf-tab:*' use-fzf-default-opts yes
# switch group using `<` and `>`
zstyle ':fzf-tab:*' switch-group '<' '>'
# Bind tab to cycle through menu options
zstyle ':fzf-tab:*' fzf-flags '--bind=tab:down,btab:up'


### EZA
alias ls='eza --color=auto --icons=auto --group-directories-first'
alias l='eza -lh --icons=auto --group-directories-first'
alias ll="eza -lah --icons=auto --git --group-directories-first"
alias la="eza -a --icons=auto"
alias lt="eza --tree --level=2 --icons=auto"
alias lsize="eza -lah --sort=size --reverse --icons=auto"
alias ltime="eza -lah --sort=modified --reverse --icons=auto"

# Added by MTPLX.app — terminal command
export PATH="$HOME/.mtplx/bin:$PATH"

# Added by cua-driver-rs installer — see https://github.com/trycua/cua
export PATH="/Users/sahil/.local/bin:$PATH"
# >>> lean-ctx wrap codex >>>
export OPENAI_BASE_URL="http://127.0.0.1:4444/v1"
# <<< lean-ctx wrap codex <<<
# lean-ctx shell hook — begin
if [ -f "/Users/sahil/.config/lean-ctx/shell-hook.zsh" ]; then
. "/Users/sahil/.config/lean-ctx/shell-hook.zsh"
fi
# lean-ctx shell hook — end
export PATH="/opt/homebrew/opt/libpq/bin:$PATH"

# >>> lean-ctx agent aliases >>>
alias claude='LEAN_CTX_AGENT=1 BASH_ENV="$HOME/.bashenv" claude'
alias codebuddy='LEAN_CTX_AGENT=1 BASH_ENV="$HOME/.bashenv" codebuddy'
alias codex='LEAN_CTX_AGENT=1 BASH_ENV="$HOME/.bashenv" codex'
alias gemini='LEAN_CTX_AGENT=1 BASH_ENV="$HOME/.bashenv" gemini'
# <<< lean-ctx agent aliases <<<

# >>> lean-ctx proxy env >>>
# ANTHROPIC_BASE_URL omitted: Claude Pro/Max subscription authenticates against api.anthropic.com directly (set ANTHROPIC_API_KEY to route Claude through the proxy)
# OPENAI_BASE_URL omitted: Codex is signed in with a ChatGPT subscription, whose token only authenticates against chatgpt.com (set OPENAI_API_KEY to route OpenAI through the proxy)
export GEMINI_API_BASE_URL="http://127.0.0.1:4444"
# Grok proxy env omitted: run `grok login` (subscription) or set XAI_API_KEY to route Grok through lean-ctx
# Command Code omitted (no ~/.commandcode auth — run `cmd login` or set COMMAND_CODE_API_KEY)
# <<< lean-ctx proxy env <<<
