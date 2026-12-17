# Remove welcome message
set -g -x fish_greeting ''

# Unbind CTRL+D that exit the terminal
# https://github.com/fish-shell/fish-shell/issues/5593
bind \cd true

# Check if SSH agent is running, if not, start it
if not pgrep -u (id -u) ssh-agent > /dev/null
  eval (ssh-agent -c)
end

# Automatically add SSH key
ssh-add ~/.ssh/id_ed25519 2>/dev/null

# Claude Code, uv and other user installs
fish_add_path ~/.local/bin

# fnm (Node.js versions), switches version on cd when a project pins one
if test -d ~/.local/share/fnm
  fish_add_path ~/.local/share/fnm
  fnm env --use-on-cd --shell fish | source
end

# Starship
starship init fish | source

# Autojump
# Python error fix: https://stackoverflow.com/a/61608129
# if test -f /home/pierre/.autojump/share/autojump/autojump.fish
#   . /home/pierre/.autojump/share/autojump/autojump.fish
# end
test -f /usr/share/autojump/autojump.fish; and . /usr/share/autojump/autojump.fish

# Yarn
# Declare global bin path
# Found with: yarn global bin
set -gx PATH $PATH:/home/pierre/.yarn/bin

abbr -a exti exit
abbr -a gti git

abbr -a bat batcat

abbr -a npm-pre-publish "npm pack && tar -xvzf *.tgz"

abbr -a docker-backend-up docker

# Bun
set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH


abbr -a p pnpm

# pnpm
set -gx PNPM_HOME "/home/pierre/.local/share/pnpm"
if not string match -q -- $PNPM_HOME $PATH
  set -gx PATH "$PNPM_HOME" $PATH
end
# pnpm end

# encore
set --export ENCORE_INSTALL "$HOME/.encore"
set --export PATH $ENCORE_INSTALL/bin $PATH

# Tokens (GITHUB_TOKEN, ...) live in ~/.secrets, never in git.
test -r ~/.secrets; and source ~/.secrets
