local return_code="%(?..%F{\${AYU[red]}} %?↵%f)"
# Each machine colors user@host its own way: power is purple, and any other host
# picks a color from a hash of its name. Root stays red on every host.
local host_color=purple
if [[ ${HOST%%.*} != power ]]; then
  local -a host_colors=(green mint yellow)
  local -i host_hash=0
  local c=
  for c in ${(s::)HOST%%.*}; do (( host_hash += #c )); done
  host_color=${host_colors[host_hash % $#host_colors + 1]}
fi
local user_host="%B%(!.%F{\${AYU[red]}}.%F{\${AYU[${host_color}]}})%n@%m%f "
local user_symbol='%(!.#.$)'
local current_dir="%B%F{\${AYU[blue]}}%~ %f"

local vcs_branch='$(git_prompt_info)'
local venv_prompt='$(virtualenv_prompt_info)'
local kube_context='$(kubectx_prompt_info)'

local _newline=$'\n'
local _lineup=$'\e[1A'
local _linedown=$'\e[1B'

PROMPT="╭─${user_host}${current_dir}${vcs_branch}${venv_prompt}
╰─%B${user_symbol}%b "
RPROMPT="%{${_lineup}%}${kube_context}%B${return_code} %b%{${_linedown}%}"

# git_prompt_info and virtualenv_prompt_info run in a command substitution,
# whose output PROMPT_SUBST does not expand again, so these hold resolved colors.
_custom_theme_colors() {
  ZSH_THEME_GIT_PROMPT_PREFIX="%F{${AYU[orange]}}‹"
  ZSH_THEME_GIT_PROMPT_SUFFIX="› %f"
  ZSH_THEME_GIT_PROMPT_DIRTY="%F{${AYU[red]}}●%F{${AYU[orange]}}"
  ZSH_THEME_GIT_PROMPT_CLEAN="%F{${AYU[orange]}}"

  ZSH_THEME_VIRTUAL_ENV_PROMPT_PREFIX="%F{${AYU[green]}}‹"
  ZSH_THEME_VIRTUAL_ENV_PROMPT_SUFFIX="› %f"
}
_custom_theme_colors
add-zsh-hook precmd _custom_theme_colors
