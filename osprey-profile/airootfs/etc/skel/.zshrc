# Osprey OS default zsh configuration
autoload -Uz compinit && compinit
setopt HIST_IGNORE_DUPS SHARE_HISTORY AUTO_CD
PROMPT='%F{cyan}[osprey]%f %F{blue}%~%f %# '
alias ll='ls -lah --color=auto'
