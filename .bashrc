#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Aliases
alias l='ls -a --color=auto'          # List all files, including hidden, with color
alias la='ls -A --color=auto'         # List all files (except . and ..) with color
alias ll='ls -l --color=auto'         # Long format with color
alias lll='ls -lh --color=auto'       # Long format with human-readable sizes and color
alias lla='ls -la --color=auto'       # Long format with all files and color
alias ..='cd ..'                       # Go up one directory
alias ...='cd ../..'                   # Go up two directories
alias grep='grep --color=auto'         # Highlight matches in grep
alias clipboard="xclip -selection clipboard"
alias wifi="nmcli device wifi list"
alias youtube-audio="youtube-dl -f bestaudio --extract-audio --audio-format mp3 --audio-quality 0"
alias gitsync="git fetch origin && git reset --hard origin/master"
alias gitoverwrite="git push --force origin master"
alias diskspace="du -S | sort -n -r |more"

# Setting the prompt with additional information
PS1='[\u@\h \W]\$ '
alias status='BAT=$(cat /sys/class/power_supply/BAT0/capacity); WIFI=$(nmcli -t -f active,ssid dev wifi | grep "^yes" | cut -d":" -f2); DATE=$(date "+%a %I:%M %p"); MEM=$(free -h | awk "/^Mem:/ {print \$3 \"/\" \$2}"); DISK=$(df -h / | awk "NR==2 {print \$3 \"/\" \$2}"); echo "BAT: ${BAT}% | WiFi: $WIFI | MEM: $MEM | DISK: $DISK | $DATE"'

# Extract utility
# Usage: extract <file>
extract() {
    if [ -z "$1" ]; then
        echo "Usage: extract <file>"
        echo "Supported formats: tar.gz, tar.bz2, tar.xz, zip, rar, 7z, gz, bz2, xz, tar, deb, rpm, Z, jar, war"
        return 1
    fi
    
    if [ ! -f "$1" ]; then
        echo "Error: '$1' is not a valid file"
        return 1
    fi
    
    case "$1" in
        *.tar.bz2|*.tbz2)   tar xjf "$1"     ;;
        *.tar.gz|*.tgz)     tar xzf "$1"     ;;
        *.tar.xz|*.txz)     tar xJf "$1"     ;;
        *.tar.zst)          tar --zstd -xf "$1" ;;
        *.tar)              tar xf "$1"      ;;
        *.bz2)              bunzip2 "$1"     ;;
        *.gz)               gunzip "$1"      ;;
        *.xz)               unxz "$1"        ;;
        *.zip)              unzip "$1"       ;;
        *.rar)              unrar x "$1"     ;;
        *.7z)               7z x "$1"        ;;
        *.Z)                uncompress "$1"  ;;
        *.deb)              ar x "$1"        ;;
        *.rpm)              rpm2cpio "$1" | cpio -idmv ;;
        *.jar|*.war)        unzip "$1"       ;;
        *.zst)              unzstd "$1"      ;;
        *)
            echo "Error: '$1' - unknown archive format"
            return 1
            ;;
    esac
    
    if [ $? -eq 0 ]; then
        echo "Successfully extracted: $1"
    else
        echo "Error: Failed to extract '$1'"
        return 1
    fi
}

#brightness function usage:
#brightness           # Show current brightness
#brightness 50        # Set to 50%
#brightness 0.5       # Set to 0.5% (supports decimals)
#brightness 50%       # Set to 50% (% is optional)
#brightness =5000     # Set to absolute value 5000
brightness() {
    local backlight_path="/sys/class/backlight"
    local device=$(ls "$backlight_path" 2>/dev/null | head -n1)
    
    [ -z "$device" ] && echo "No backlight device found" && return 1
    
    local max=$(cat "$backlight_path/$device/max_brightness")
    local curr=$(cat "$backlight_path/$device/brightness")
    
    if [ -z "$1" ]; then
        awk -v c="$curr" -v m="$max" 'BEGIN {printf "Current: %.1f%% (%d/%d)\n", c*100/m, c, m}'
        return 0
    fi
    
    local new
    case "$1" in
        =*) 
            new="${1#=}"
            ;;
        +*|-*)
            new=$(awk -v c="$curr" -v m="$max" -v d="${1}" 'BEGIN {
                curr_pct = c * 100 / m
                new_pct = curr_pct + d
                if (new_pct < 1) new_pct = 1
                if (new_pct > 100) new_pct = 100
                printf "%.0f", m * new_pct / 100
            }')
            ;;
        *)
            new=$(awk -v m="$max" -v p="${1%\%}" 'BEGIN {
                val = m * p / 100
                if (val < 1) val = 1
                printf "%.0f", val
            }')
            ;;
    esac
    
    [ "$new" -gt "$max" ] && new="$max"
    [ "$new" -lt 1 ] && new=1
    
    echo "$new" | sudo tee "$backlight_path/$device/brightness" > /dev/null
    awk -v n="$new" -v m="$max" 'BEGIN {printf "Set to: %.1f%% (%d/%d)\n", n*100/m, n, m}'
}

fixnames() {
    local preview=false
    if [ "$1" = "-p" ] || [ "$1" = "--preview" ]; then
        preview=true
        shift
    fi
    
    local target_dir="${1:-.}"
    
    for f in "$target_dir"/*; do
        [ -e "$f" ] || continue
        local basename=$(basename "$f")
        local new=$(echo "$basename" | sed 's/[^a-zA-Z0-9._-]/-/g; s/-\+/-/g; s/^-\|-$//g' | tr '[:upper:]' '[:lower:]')
        
        if [ "$basename" != "$new" ]; then
            if $preview; then
                echo "$basename -> $new"
            else
                mv -n "$target_dir/$basename" "$target_dir/$new" && echo "Renamed: $basename -> $new"
            fi
        fi
    done
}
