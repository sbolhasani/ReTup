#!/bin/bash
# ReTup. Requires Bash 4.2+ and an ANSI terminal. UI uses only Bash builtins.
if (( BASH_VERSINFO[0] < 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 2) )); then printf 'Bash 4.2+ required.\n' >&2; exit 1; fi
if [[ ! -t 0 || ! -t 1 ]]; then printf 'Run in an interactive terminal.\n' >&2; exit 1; fi
declare -A label options defaults hint name fields steps description children
declare -a home
field_def() { label[$1]=$2; options[$1]=$3; defaults[$1]=$4; hint[$1]=$5; }
task_def() { name[$1]=$2; description[$1]=$3; fields[$1]=$4; steps[$1]=$5; }
field_def location 'Server location' 'Outside Iran|Inside Iran' 'Outside Iran' 'Location helps choose a repository strategy.'
field_def repository 'APT repository' 'Keep existing|Iranian mirror|Official repositories|Custom URL' 'Keep existing' 'Mirror selection is explicit; no source is switched automatically.'
field_def repository_url 'Custom APT mirror URL' '' '' 'Required when the APT repository is Custom URL.'
field_def upgrade 'Update mode' 'Refresh + upgrade|Refresh only|Skip' 'Refresh + upgrade' ''
field_def packages 'Base packages' 'Install standard tools|Skip' 'Install standard tools' 'curl, git, ca-certificates, unzip, jq and basic diagnostics.'
field_def package_names 'Package names' '' '' 'Space-separated APT package names.'
field_def timezone Timezone 'Keep current|Asia/Tehran|UTC|Custom' 'Keep current' ''
field_def timezone_custom 'Custom timezone' '' '' 'Example: Europe/Berlin.'
field_def hostname Hostname '' '' 'Leave empty to keep current.'
field_def ssh 'SSH service' 'Keep current|Install / enable OpenSSH' 'Install / enable OpenSSH' ''
field_def ssh_port 'SSH port' '' 22 'Use the actual SSH port before enabling the firewall.'
field_def ssh_root 'Root login' 'Keep current|Key only|Disable|Password allowed' 'Keep current' ''
field_def ssh_password 'Password authentication' 'Keep current|Enable|Disable' 'Keep current' ''
field_def username Username '' '' 'Existing or new user name.'
field_def user_role 'User role' 'Standard|sudo' Standard ''
field_def firewall Firewall 'Keep current|Configure UFW|Disable UFW' 'Keep current' 'SSH access must remain allowed before activating UFW.'
field_def ports 'Additional inbound ports' '' '' 'Examples: 80/tcp 443/tcp. SSH is handled separately.'
field_def rule 'Firewall rule' '' '' 'Example: allow 443/tcp or deny 25/tcp.'
field_def proxy_mode 'Proxy configuration' 'Keep current|HTTP(S)|SOCKS5|Remove proxy' 'Keep current' ''
field_def proxy_url 'Proxy endpoint' '' '' 'Example: http://proxy.example:3128; no credentials.'
field_def no_proxy NO_PROXY '' localhost,127.0.0.1,::1 ''
field_def proxy_target 'Apply to' 'System environment|APT|Docker daemon|Git|systemd service' 'System environment' ''
field_def service_name 'Service name' '' '' 'Example: docker.service.'
field_def dns 'DNS configuration' 'Keep current|Custom DNS' 'Keep current' ''
field_def dns_servers 'DNS servers' '' '' 'Space-separated resolver IP addresses.'
field_def docker_source 'Docker installation' 'Official Docker repository|Distribution package' 'Official Docker repository' ''
field_def docker_mirror 'Docker registry mirror' 'Keep current|Direct Docker Hub|Custom mirror URL' 'Keep current' ''
field_def docker_mirror_url 'Custom registry mirror URL' '' '' 'Example: https://registry.example.org.'
field_def registry 'Registry hostname' '' docker.io ''
field_def image 'Image reference' '' '' 'Example: nginx:stable or registry.example.org/app:v1.'
field_def archive 'Archive path' '' '' 'Absolute file path on the server.'
field_def project_source 'Project source' 'Git repository|Local directory|ZIP archive' 'Git repository' ''
field_def project_path 'Repository URL / path' '' '' 'Location of the project'"'"'s Compose files.'
field_def project_name 'Compose project name' '' '' 'Name used to identify this project.'
field_def deploy_dir 'Deployment directory' '' /opt/stacks ''
field_def project_op 'Project operation' 'Status|Start|Stop|Restart|Update|Logs|Remove' Status ''
field_def reverse_proxy 'Reverse proxy' 'Nginx|Caddy|Traefik' Caddy ''
field_def domain Domain '' '' 'Example: app.example.org.'
field_def upstream Upstream '' 127.0.0.1:8080 ''
field_def ssl 'TLS certificates' 'No TLS changes|Automatic HTTPS / ACME' 'No TLS changes' ''
field_def email 'ACME contact email' '' '' ''
field_def swap 'Swap size' 'Keep current|1 GiB|2 GiB|4 GiB|8 GiB|Remove' 'Keep current' ''
field_def fail2ban Fail2ban 'Keep current|Enable|Disable' Enable ''
field_def security_updates 'Automatic security updates' 'Keep current|Enable|Disable' 'Keep current' ''
field_def backup_target 'Backup destination' '' /var/backups/server-toolkit ''
field_def backup_scope 'Backup scope' 'System configuration|Docker volumes|Both' Both ''
field_def maintenance Cleanup 'None|APT cache|Unused package candidates|Unused Docker images' None ''
field_def diagnostic 'Diagnostic scope' 'All|CPU / memory / disk|Network / DNS|Services|Listening ports|Docker' All ''
task_def q0 'Prepare New Server' 'Set up a clean Ubuntu or Debian server with the essential tools and access settings.' 'location repository repository_url upgrade packages timezone timezone_custom ssh ssh_port firewall ports proxy_mode proxy_url no_proxy' 'Review OS and network|Configure selected APT repository / proxy|Update packages and install base tools|Configure timezone and SSH|Review firewall rules'
task_def q1 'Prepare Server + Docker' 'Complete the basic server setup and install Docker Engine and Compose.' 'location repository repository_url upgrade packages timezone timezone_custom ssh ssh_port firewall ports proxy_mode proxy_url no_proxy docker_source docker_mirror docker_mirror_url' 'Review OS and network|Configure selected APT repository / proxy|Update packages and install base tools|Configure timezone and SSH|Review firewall rules|Install Docker Engine and Compose|Configure selected Docker registry mirror'
task_def q2 'Prepare Server + Docker + Project' 'Prepare a server, install Docker, and deploy a Compose project in one guided flow.' 'location repository repository_url upgrade packages timezone timezone_custom ssh ssh_port firewall ports proxy_mode proxy_url no_proxy docker_source docker_mirror docker_mirror_url project_source project_path project_name deploy_dir' 'Review OS and network|Configure selected APT repository / proxy|Update packages and install base tools|Configure timezone and SSH|Review firewall rules|Install Docker Engine and Compose|Configure selected Docker registry mirror|Obtain project files|Review Compose configuration|Pull images and start services'
task_def q3 'Prepare Web Server' 'Prepare the server and configure a reverse proxy, with optional TLS.' 'location repository repository_url upgrade packages timezone timezone_custom ssh ssh_port firewall ports proxy_mode proxy_url no_proxy reverse_proxy domain upstream ssl email' 'Review OS and network|Configure selected APT repository / proxy|Update packages and install base tools|Configure timezone and SSH|Review firewall rules|Configure reverse proxy|Configure TLS if selected'
task_def q4 'Update & Maintain Server' 'Update the system and review optional cleanup and diagnostics.' 'upgrade maintenance diagnostic' 'Refresh package information|Apply selected updates|Review cleanup candidates|Review diagnostics'
task_def m0 'System & Packages' 'Update packages and configure essential system settings.' '' ''
task_def m0_0 'Refresh / upgrade packages' 'Configure the APT update operation.' upgrade 'Refresh package information|Apply selected upgrade mode'
task_def m0_1 'Install base packages' 'Install the standard administration tools.' packages 'Review base packages|Install selected tools'
task_def m0_2 'Install custom packages' 'Enter the APT packages you want installed.' package_names 'Validate package names|Install packages'
task_def m0_3 'Hostname & timezone' 'Configure host name and system time.' 'hostname timezone timezone_custom' 'Review host configuration'
task_def m0_4 'Manage swap' 'Plan a swap configuration.' swap 'Review available disk space|Configure swap'
children[m0]='m0_0 m0_1 m0_2 m0_3 m0_4'
task_def m1 'Repositories & Mirrors' 'Choose Iranian, official, existing, or custom package sources.' '' ''
task_def m1_0 'Configure APT mirror' 'Select the repository strategy and optional custom URL.' 'location repository repository_url' 'Inspect current sources|Back up configuration|Configure selected repository'
task_def m1_1 'Test mirrors' 'Compare mirror reachability before switching.' 'location repository repository_url' 'Test repository reachability|Review latency and availability'
task_def m1_2 'Restore repository settings' 'Restore a previously backed-up APT source configuration.' backup_target 'Find compatible backup|Review restore plan'
children[m1]='m1_0 m1_1 m1_2'
task_def m2 'Network & DNS' 'Manage name resolution and inspect network connectivity.' '' ''
task_def m2_0 'Configure DNS' 'Choose current or custom DNS resolvers.' 'dns dns_servers' 'Inspect resolver configuration|Review selected resolvers'
task_def m2_1 'Check connectivity' 'Plan basic network and DNS diagnostics.' diagnostic 'Review connectivity and DNS'
children[m2]='m2_0 m2_1'
task_def m3 'Proxy Management' 'Manage proxies for the system or an individual package, daemon, or service.' '' ''
task_def m3_0 'System proxy' 'Set the proxy environment and exclusions.' 'proxy_mode proxy_url no_proxy' 'Review system proxy'
task_def m3_1 'Proxy for service / tool' 'Keep proxy settings isolated to a selected target.' 'proxy_target service_name proxy_mode proxy_url no_proxy' 'Review target-specific configuration'
task_def m3_2 'Remove proxy' 'Select the target from which to remove proxy settings.' 'proxy_target service_name' 'Review proxy settings for removal'
children[m3]='m3_0 m3_1 m3_2'
task_def m4 'SSH & Users' 'Configure remote access and local users.' '' ''
task_def m4_0 'SSH configuration' 'Review SSH service, port, root and password settings.' 'ssh ssh_port ssh_root ssh_password' 'Validate SSH configuration|Preserve existing access'
task_def m4_1 'Create / manage user' 'Select a user name and access role.' 'username user_role' 'Review user and permissions'
children[m4]='m4_0 m4_1'
task_def m5 'Firewall & Security' 'Configure inbound access and server protection.' '' ''
task_def m5_0 'Configure firewall' 'Review UFW configuration and SSH access.' 'firewall ssh_port ports' 'Preserve SSH access|Review firewall rules'
task_def m5_1 'Add / remove firewall rule' 'Describe the rule change to be reviewed.' rule 'Review proposed rule'
task_def m5_2 'Security services' 'Configure Fail2ban and automatic security updates.' 'fail2ban security_updates' 'Review security preferences'
children[m5]='m5_0 m5_1 m5_2'
task_def m6 'Docker Management' 'Install Docker, configure registries, and move container images.' '' ''
task_def m6_0 'Install Docker & Compose' 'Choose installation source and registry settings.' 'docker_source docker_mirror docker_mirror_url' 'Install Docker Engine and Compose|Configure selected Docker registry mirror'
task_def m6_1 'Configure registry mirror' 'Configure direct Docker Hub or a custom registry mirror.' 'docker_mirror docker_mirror_url' 'Review Docker daemon configuration'
task_def m6_2 'Pull Docker image' 'Enter the exact image reference to pull.' image 'Resolve image source|Pull image'
task_def m6_3 'Registry login' 'Select the registry; credentials will be requested only during real execution.' registry 'Review registry authentication target'
task_def m6_4 'Export Docker image' 'Plan saving a local container image.' 'image archive' 'Review image and archive destination'
task_def m6_5 'Import Docker image' 'Plan loading an image archive.' archive 'Review image archive'
task_def m6_6 'Docker status' 'Review Docker service and resource diagnostics.' '' 'Review Docker installation and running containers'
children[m6]='m6_0 m6_1 m6_2 m6_3 m6_4 m6_5 m6_6'
task_def m7 'Docker Projects' 'Deploy and manage Docker Compose projects independently of server setup.' '' ''
task_def m7_0 'Deploy project' 'Select a Compose project source and destination.' 'project_source project_path project_name deploy_dir' 'Obtain project files|Review Compose configuration|Pull images and start services'
task_def m7_1 'Manage existing project' 'Select a project and operation.' 'project_name project_op' 'Locate Compose project|Review selected operation'
children[m7]='m7_0 m7_1'
task_def m8 'Reverse Proxy & SSL' 'Configure proxy routing and TLS.' '' ''
task_def m8_0 'Configure reverse proxy' 'Select Nginx, Caddy, or Traefik and its upstream.' 'reverse_proxy domain upstream ssl email' 'Review reverse proxy settings|Review TLS configuration'
task_def m8_1 'TLS configuration' 'Review domain and certificate settings.' 'domain ssl email' 'Review domain and certificate settings'
children[m8]='m8_0 m8_1'
task_def m9 'Backup & Restore' 'Plan configuration and Docker volume backups.' '' ''
task_def m9_0 'Create backup' 'Choose a scope and directory.' 'backup_scope backup_target' 'Review files and volumes|Review destination'
task_def m9_1 'Restore backup' 'Choose the backup scope and source directory.' 'backup_scope backup_target' 'Locate compatible backup|Review expected restore changes'
children[m9]='m9_0 m9_1'
task_def m10 Diagnostics 'Inspect planned system, network, service, and Docker diagnostics.' '' ''
task_def m10_0 'System diagnostics' 'Select a diagnostic scope.' diagnostic 'Run selected diagnostics|Review output'
children[m10]=m10_0
home=( q0 q1 q2 q3 q4 m0 m1 m2 m3 m4 m5 m6 m7 m8 m9 m10 settings last exit_app)
task_def settings 'Session defaults' 'Keep defaults until you exit.' "${fields[q1]} deploy_dir" ''
task_def last 'Last preview' 'Reopen the most recent preview.' '' ''
task_def exit_app 'Exit' 'Close the toolkit.' '' ''
task_def back 'Back' 'Return to main menu.' '' ''
# Each submenu can be used independently.
options[proxy_target]='APT|Docker daemon|Git|systemd service'
defaults[proxy_target]=APT
fields[m6_2]='image docker_mirror docker_mirror_url'
name[m6_2]='Pull Docker image'
options[reverse_proxy]='Caddy|Nginx'
fields[m7_1]='project_name deploy_dir project_op'
fields[m8_1]='domain email'
name[m8_1]='Enable TLS on existing Nginx site'
options[proxy_target]+='|System environment'
hint[repository_url]='Enter the base URL including /ubuntu or /debian.'
hint[backup_target]='For restore, enter a specific snapshot directory.'
hint[ssh_port]='Retain existing SSH ports and add this port.'
hint[rule]='Example: delete allow 443/tcp'
name[m9_1]='Restore into staging directory'
description[m9_1]='Extract a trusted backup into a separate directory.'
description[m10]='Inspect system, network, services and Docker.'
defaults[ssh_port]=${SSH_CONNECTION##* }
defaults[ssh_port]=${defaults[ssh_port]:-22}
declare -a recent=()
trap 'printf "\033[0m\033[?25h\033[?1049l"' EXIT
trap 'exit 130' INT TERM HUP
printf '\033[?1049h\033[?25l'
read_key() {
    local c next seq=''
    IFS= read -rsn1 c || exit 0
    case $c in
        '') key=enter ;;
        $'\033')
            key=back
            if IFS= read -rsn1 -t 0.12 next && [[ $next == '[' || $next == O ]]; then
                while IFS= read -rsn1 -t 0.12 next; do
                    seq+=$next
                    [[ $next == [A-Za-z~] || ${#seq} -gt 10 ]] && break
                done
                case $seq in
                    A) key=up;; B) key=down;; C) key=right;; D) key=left;;
                    H|1~|7~) key=home;; F|4~|8~) key=end;;
                    5~) key=pgup;; 6~) key=pgdown;; *) key=none;;
                esac
            fi ;;
        k) key=up;; j) key=down;; q) key=back;; *) key=$c;;
    esac
}
header() {
    printf '\033[H\033[2J\033[1;36m  LINUX SERVER TOOLKIT\033[0m     \033[33mReTup 0.2\033[0m\n'
    printf '  \033[1m%.48s\033[0m   %s\n\n' "$1" "$2"
}
row() {
    if (( $1 == pos )); then
        printf '\033[30;46m > %-54.54s\033[0m\n' "$2"
    else
        printf '   %.54s\n' "$2"
    fi
}
# Local variables from the active menu: pos, count, first.
navigate() {
    case $key in
        up) pos=$(((pos+count-1)%count));;
        down) pos=$(((pos+1)%count));;
        home) pos=0;; end) pos=$((count-1));;
        pgup) ((pos-=10)); ((pos<0)) && pos=0;;
        pgdown) ((pos+=10)); ((pos>=count)) && pos=$((count-1));;
    esac
}
window() {
    ((pos<first)) && first=$pos
    ((pos>=first+10)) && first=$((pos-9))
    ((first>count-10)) && first=$((count-10))
    ((first<0)) && first=0
}
visible_field() {
    case $1 in
        repository_url) [[ ${v[repository]} == 'Custom URL' || ${v[repository]} == Iranian* ]];;
        timezone_custom) [[ ${v[timezone]} == Custom ]];;
        proxy_url|no_proxy) [[ ${v[proxy_mode]} == 'HTTP(S)' || ${v[proxy_mode]} == SOCKS5 ]];;
        service_name) [[ ${v[proxy_target]} == 'systemd service' ]];;
        dns_servers) [[ ${v[dns]} == 'Custom DNS' ]];;
        docker_mirror_url) [[ ${v[docker_mirror]} == 'Custom mirror URL' ]];;
        email) [[ ${v[ssl]} == 'Automatic HTTPS / ACME' ]];;
        ports) [[ ${v[firewall]} == 'Configure UFW' ]];;
        *) return 0;;
    esac
}
edit_value() {
    local k=$1 text=${v[$1]}
    while :; do
        header "${label[$k]}" Edit
        printf '  %.56s\n  %.56s\n\n  Do not enter passwords or tokens.\n\n  > %s\033[?25h' "${hint[$k]}" "${hint[$k]:56}" "${text: -50}"
        if (( ${#text}<50 )); then printf '%s' "$text"; fi
        printf '\033[?25l\n\n  Enter Save   Esc Cancel   Ctrl-U Clear\n'
        IFS= read -rsn1 ch || exit 0
        case $ch in
            '') v[$k]=$text; return;;
            $'\033') return;;
            $'\177'|$'\b') text=${text%?};;
            $'\025') text='';;
            [[:print:]]) (( ${#text}<512 )) && text+=$ch;;
        esac
    done
}
preview() {
    local title=$1 pos=0 first=0 i
    shift
    local -a lines=("$@")
    local count=${#lines[@]}
    while :; do
        window
        header "$title" "$((pos+1))/$count"
        for ((i=first;i<count && i<first+10;i++)); do row "$i" "${lines[i]}"; done
        printf '\n  Plan only.\n  Up/Down Scroll   Enter Save preview   Esc Back\n'
        if [[ $reviewing == 1 ]]; then printf '  A Apply (confirmation required)\n'; fi
        read_key
        if [[ $reviewing == 1 && $key == [aA] ]]; then
            execute_plan
            return 0
        fi
        case $key in enter) return 0;; back) return 1;; *) navigate;; esac
    done
}
configure() {
    local id=$1 pos=0 first=0 count i k item value error='' j delta line
    local -A v=()
    local reviewing=1
    local -a keys choices plan stages
    for k in ${fields[$id]}; do v[$k]=${defaults[$k]}; done
    if [[ $id == m8_1 ]]; then v[reverse_proxy]=Nginx; v[upstream]=127.0.0.1:80; v[ssl]='Automatic HTTPS / ACME'; fi
    if [[ $id == m2_1 ]]; then v[diagnostic]='Network / DNS'; fi
    while :; do
        keys=()
        for k in ${fields[$id]}; do visible_field "$k" && keys+=("$k"); done
        count=$((${#keys[@]}+1))
        ((pos>=count)) && pos=$((count-1))
        window
        header "${name[$id]}" "$((pos+1))/$count"
        for ((i=first;i<count && i<first+10;i++)); do
            if ((i==count-1)); then
                item='Review plan'
                [[ $id == settings ]] && item='Save session defaults'
            else
                k=${keys[i]}
                value=${v[$k]:-(empty)}
                [[ ${options[$k]} ]] && value="< $value >"
                printf -v item '%-26.26s %s' "${label[$k]}" "$value"
            fi
            row "$i" "$item"
        done
        printf '\n'
        if [[ $error ]]; then printf '  \033[33m%.56s\033[0m\n' "$error"
        elif ((pos<count-1)); then printf '  %.56s\n' "${hint[${keys[pos]}]}"
        else printf '  Check your selections before continuing.\n'; fi
        printf '  Arrows Change / Move   Enter Select   Esc Back\n  R Review or save defaults\n'
        read_key
        error=''
        case $key in
            back) return;;
            r|R) pos=$((count-1)); key=enter;;
            enter|left|right) ;;
            *) navigate; continue;;
        esac
        if ((pos<count-1)); then
            k=${keys[pos]}
            if [[ ${options[$k]} ]]; then
                IFS='|' read -ra choices <<< "${options[$k]}"
                delta=1
                [[ $key == left ]] && delta=-1
                for j in "${!choices[@]}"; do
                    if [[ ${choices[j]} == "${v[$k]}" ]]; then
                        v[$k]=${choices[(j+delta+${#choices[@]})%${#choices[@]}]}
                        break
                    fi
                done
            elif [[ $key == enter ]]; then edit_value "$k"; fi
            continue
        fi
        [[ $key == enter ]] || continue
        plan=('SETTINGS')
        for i in "${!keys[@]}"; do
            k=${keys[i]}; value=${v[$k]}
            case $k in
                ssh_port) [[ $value =~ ^[0-9]{1,5}$ ]] && ((10#$value>=1 && 10#$value<=65535)) || error='SSH port must be 1-65535.';;
                repository_url|docker_mirror_url) [[ $value =~ ^https?://[^[:space:]]+$ ]] || error='Enter an HTTP or HTTPS mirror URL.';;
                proxy_url|service_name|timezone_custom|dns_servers|package_names|username|rule|image|archive|project_path|project_name|deploy_dir|domain|registry|backup_target)
                    [[ $value =~ [^[:space:]] ]] || error="${label[$k]} is required.";;
            esac
            if [[ $error ]]; then pos=$i; break; fi
            line="${label[$k]} = ${value:-(empty)}"
            while [[ $line ]]; do plan+=("${line:0:54}"); line=${line:54}; done
        done
        [[ $error ]] && continue
        if [[ $id == settings ]]; then
            for k in ${fields[$id]}; do defaults[$k]=${v[$k]}; done
            return
        fi
        IFS='|' read -ra stages <<< "${steps[$id]}"
        if [[ $id == q[0-3] ]]; then
            plan+=('Proxy scope: APT and current run')
            if [[ $id == q1 || $id == q2 ]]; then plan+=('Proxy also applies to Docker daemon'); fi
        fi
        if [[ ${v[docker_mirror]} && ${v[docker_mirror]} != Keep* ]]; then plan+=('Changing the registry mirror restarts Docker'); fi
        plan+=('WORKFLOW OUTLINE' "${stages[@]}")
        if preview "${name[$id]}" "${plan[@]}"; then
            recent=("${name[$id]}" "${plan[@]}")
            return
        fi
    done
}
menu() {
    local title=$1 pos=0 first=0 i id group text count
    shift
    local -a ids=("$@")
    count=${#ids[@]}
    while :; do
        window
        header "$title" "$((pos+1))/$count"
        for ((i=first;i<count && i<first+10;i++)); do
            id=${ids[i]}
            group=''
            if [[ $title == 'Main menu' ]]; then
                case $id in q*) group='Quick   | ';; m*) group='Manual  | ';; *) group='        | ';; esac
            fi
            row "$i" "$group${name[$id]}"
        done
        id=${ids[pos]}
        text=${description[$id]}
        printf '\n  \033[36m%.56s\n  %.56s\033[0m\n  Up/Down Move   Enter Select   Esc Back   q Back\n' "$text" "${text:56}"
        read_key
        case $key in
            back) return;;
            enter)
                case $id in
                    exit_app|back) return;;
                    last) if ((${#recent[@]})); then preview "${recent[@]}"; else preview 'Last preview' 'No saved preview in this session.'; fi;;
                    *) if [[ ${children[$id]} ]]; then menu "${name[$id]}" ${children[$id]} back; else configure "$id"; fi;;
                esac;;
            *) navigate;;
        esac
    done
}
# Execution runs in an isolated subshell. Never evaluate form input as shell code.
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
port_ok() { [[ $1 =~ ^[0-9]{1,5}$ ]] && ((10#$1>=1 && 10#$1<=65535)); }
check_ports() {
    local p
    for p in "$@"; do
        [[ $p =~ ^[0-9]+(/(tcp|udp))?$ ]] && port_ok "${p%/*}" || fail "Invalid port: $p"
    done
}
confirm_change() {
    local reply
    printf '\n%s\nType YES to proceed: ' "$1"
    read -r reply
    [[ $reply == YES ]] || fail 'Cancelled.'
}
save_file() {
    local f=$1
    [[ ! -L $f ]] || fail "Refusing symbolic link: $f"
    if [[ -e $f ]]; then
        [[ -f $f ]] || fail "Not a regular file: $f"
        mkdir -p "$snapshot${f%/*}"
        cp -a -- "$f" "$snapshot$f"
        printf 'Saved %s\n' "$snapshot$f"
    fi
}
write_file() {
    local f=$1 tmp
    save_file "$f"
    mkdir -p "${f%/*}"
    tmp=$(mktemp "$f.XXXXXX")
    cat > "$tmp"
    chmod "${2:-644}" "$tmp"
    mv -fT "$tmp" "$f"
}
undo_file() {
    if [[ -f $snapshot$1 ]]; then cp -a -- "$snapshot$1" "$1"; else rm -f -- "$1"; fi
}
refresh() { apt-get -o APT::Update::Error-Mode=any update; refreshed=1; }
packages() {
    if (( !refreshed )); then refresh; fi
    apt-get --no-remove -y install "$@"
}
upgrade_os() {
    case ${v[upgrade]} in
        'Refresh only') refresh;;
        'Refresh + upgrade') refresh; apt-get --no-remove -y upgrade;;
    esac
}
base_tools() {
    if [[ ${v[packages]} != Skip ]]; then packages curl git ca-certificates unzip jq iproute2 dnsutils; fi
}
system_info() {
    local scope=${v[diagnostic]:-All}
    if [[ $scope == All || $scope == CPU* ]]; then uptime; free -h; df -h /; fi
    if [[ $scope == All || $scope == Network* ]]; then
        ip -br address || echo 'Network interface information unavailable'
        ip route || :
        getent hosts raw.githubusercontent.com || echo 'GitHub DNS resolution failed'
    fi
    if [[ $scope == All || $scope == Services ]]; then systemctl --failed --no-pager || echo 'systemd unavailable'; fi
    if [[ $scope == All || $scope == Listening* ]]; then ss -lntu || echo 'Socket information unavailable'; fi
    if [[ $scope == All || $scope == Docker ]]; then docker ps -a || echo 'Docker unavailable'; fi
}
set_time() {
    local tz=${v[timezone]}
    [[ $tz != 'Keep current' ]] || return 0
    [[ $tz != Custom ]] || tz=${v[timezone_custom]}
    [[ $tz =~ ^[a-zA-Z0-9_+/-]+$ && -f /usr/share/zoneinfo/$tz ]] || fail 'Invalid timezone'
    timedatectl set-timezone "$tz"
}
configure_sources() {
    local f url=${v[repository_url]%/} pattern changed=0
    local -a touched=()
    if [[ $ID == ubuntu ]]; then
        pattern='https?://([[:alnum:]-]+\.)?(archive|security|ports)\.ubuntu\.com/ubuntu(-ports)?/?'
        if [[ ${v[repository]} == Official* ]]; then
            case $(dpkg --print-architecture) in amd64|i386) url=https://archive.ubuntu.com/ubuntu;; *) url=https://ports.ubuntu.com/ubuntu-ports;; esac
        fi
    else
        pattern='https?://([[:alnum:]-]+\.)*(deb|ftp)\.debian\.org/debian/?'
        [[ ${v[repository]} != Official* ]] || url=https://deb.debian.org/debian
    fi
    if [[ ${v[repository]} == Keep* ]]; then
        if [[ $id == m1_1 ]]; then refresh; fi
        return 0
    fi
    [[ $url =~ ^https?://[a-zA-Z0-9.:/_~-]+$ ]] || fail 'Invalid mirror base URL'
    if [[ $id == m1_1 ]]; then
        if command -v curl >/dev/null; then curl -fLsS --max-time 20 -o /dev/null -w 'HTTP %{http_code}, %{time_total}s\n' "$url/dists/$VERSION_CODENAME/InRelease"
        else wget -T 12 -t 1 --spider "$url/dists/$VERSION_CODENAME/InRelease"; fi
        return
    fi
    local previous=/etc/apt/retup-mirror
    if [[ -f $previous ]]; then
        local old
        read -r old < "$previous"
        [[ $old =~ ^https?://[a-zA-Z0-9.:/_~-]+$ ]] || fail 'Invalid saved mirror'
        pattern="($pattern|${old//./\\.}/?)"
    fi
    for f in /etc/apt/sources.list /etc/apt/sources.list.d/*.{list,sources}; do
        [[ -f $f ]] || continue
        if grep -Eq "^[[:space:]]*(deb(-src)?[[:space:]]|URIs:).*($pattern)([[:space:]]|$)" "$f"; then
            save_file "$f"
            touched+=("$f")
        fi
    done
    (( ${#touched[@]} )) || fail 'No recognized distribution sources. Check existing mirror URLs.'
    for f in "${touched[@]}"; do
        sed -Ei "/^[[:space:]]*(deb(-src)?[[:space:]]|URIs:)/s#($pattern)[[:space:]]+#$url/ #g; /^[[:space:]]*(deb(-src)?[[:space:]]|URIs:)/s#($pattern)\$#$url/#g" "$f" || changed=1
    done
    if ((changed)) || ! apt-get -o APT::Update::Error-Mode=any update; then
        for f in "${touched[@]}"; do undo_file "$f"; done
        fail 'Mirror update failed. Original sources restored.'
    fi
    refreshed=1
    printf '%s\n' "$url" | write_file "$previous"
}
proxy_settings() {
    local target=$1 mode=${v[proxy_mode]:-Keep current} url=${v[proxy_url]} bypass=${v[no_proxy]} f service
    [[ $id != m3_2 ]] || mode='Remove proxy'
    [[ $mode != 'Keep current' ]] || return 0
    if [[ $mode != Remove* ]]; then
        [[ $url =~ ^(https?|socks5h?)://[A-Za-z0-9.-]+:[0-9]+$ ]] && port_ok "${url##*:}" || fail 'Expected scheme://host:port without credentials'
        [[ $bypass =~ ^[a-zA-Z0-9,.:*/_-]*$ ]] || fail 'Invalid NO_PROXY'
        if [[ $mode == SOCKS5 ]]; then
            [[ $url == socks5* ]] || fail 'Use socks5h://host:port'
            url=socks5h://${url#*://}
        else [[ $url == http* ]] || fail 'Use http:// or https://'; fi
        export http_proxy=$url https_proxy=$url no_proxy=$bypass HTTP_PROXY=$url HTTPS_PROXY=$url NO_PROXY=$bypass
    else unset http_proxy https_proxy no_proxy HTTP_PROXY HTTPS_PROXY NO_PROXY; fi
    case $target in
        APT) f=/etc/apt/apt.conf.d/90retup-proxy;;
        Git) if [[ $mode == Remove* ]]; then
                 if git config --system --get http.proxy >/dev/null; then git config --system --unset-all http.proxy; fi
             else git config --system http.proxy "$url"; fi; return 0;;
        System*) f=/etc/profile.d/retup-proxy.sh;;
        *) service=${v[service_name]%.service}
           [[ $target != Docker* ]] || service=docker
           [[ $service =~ ^[a-zA-Z0-9][a-zA-Z0-9@_.-]*$ ]] || fail 'Invalid service name'
           f=/etc/systemd/system/$service.service.d/90-retup-proxy.conf;;
    esac
    if [[ $mode == Remove* ]]; then save_file "$f"; rm -f "$f"
    else
        case $target in
            APT) printf 'Acquire::http::Proxy "%s";\nAcquire::https::Proxy "%s";\n' "$url" "$url";;
            System*) printf 'export http_proxy="%s" https_proxy="%s" no_proxy="%s"\nexport HTTP_PROXY="$http_proxy" HTTPS_PROXY="$https_proxy" NO_PROXY="$no_proxy"\n' "$url" "$url" "$bypass";;
            *) printf '[Service]\nEnvironment="HTTP_PROXY=%s" "HTTPS_PROXY=%s" "NO_PROXY=%s"\n' "$url" "$url" "$bypass";;
        esac | write_file "$f"
    fi
    if [[ $service ]]; then
        systemctl daemon-reload
        if systemctl is-active --quiet "$service.service"; then
            if [[ $service == ssh || $service == sshd ]]; then echo 'SSH restart deferred.'
            elif ! systemctl restart "$service.service"; then
                undo_file "$f"; systemctl daemon-reload; systemctl restart "$service.service"; fail 'Proxy change reverted'
            fi
        fi
    fi
}
firewall_config() {
    local p
    local -a ports
    [[ ${v[firewall]} != 'Keep current' ]] || return 0
    if [[ ${v[firewall]} == Disable* ]]; then confirm_change 'Disable UFW?'; ufw --force disable; return; fi
    read -ra ports <<< "${v[ports]}"
    check_ports "${ports[@]}" "${v[ssh_port]}"
    packages ufw
    ufw allow "${v[ssh_port]}/tcp"
    if [[ $connected ]]; then ufw allow "$connected/tcp"; fi
    if command -v sshd >/dev/null; then
        while read -r p; do ufw allow "$p/tcp"; done < <(sshd -T | awk '$1=="port"{print $2}')
    fi
    for p in "${ports[@]}"; do ufw allow "$p"; done
    ufw --force enable
    ufw status
}
ssh_config() {
    local f=/etc/ssh/sshd_config.d/00-retup.conf port=${v[ssh_port]} auth=${v[ssh_password]} rootlogin=${v[ssh_root]}
    if [[ $id != m4_0 && ${v[ssh]} == Keep* ]]; then return 0; fi
    if [[ ${v[ssh]} != Keep* ]]; then packages openssh-server; systemctl enable --now ssh; fi
    [[ $id == m4_0 || ${v[ssh]} != Keep* ]] || return 0
    mkdir -p /run/sshd
    sshd -t
    local effective
    effective=$(sshd -T)
    if grep -qx "port $port" <<< "$effective" && [[ $auth != Enable && $auth != Disable && $rootlogin != Disable && $rootlogin != 'Key only' && $rootlogin != Password* ]]; then return 0; fi
    grep -Eq '^[[:space:]]*Include[[:space:]]+/etc/ssh/sshd_config.d/\*.conf' /etc/ssh/sshd_config || fail 'SSH drop-ins unavailable'
    if systemctl is-active --quiet ssh.socket && ! grep -qx "port $port" <<< "$effective"; then fail 'Socket-activated SSH: change the listening port separately.'; fi
    confirm_change "Change SSH settings? Keep this session open and verify a second login. Existing active SSH ports will be retained."
    if command -v ufw >/dev/null && ufw status | grep -q 'Status: active'; then ufw allow "$port/tcp"; fi
    {
        awk '$1=="port"{print "Port "$2}' <<< "$effective"
        if ! grep -qx "port $port" <<< "$effective"; then echo "Port $port"; fi
        case $auth in Enable) echo 'PasswordAuthentication yes';; Disable) echo 'PasswordAuthentication no';; *) awk '$1=="passwordauthentication"{print "PasswordAuthentication "$2}' <<< "$effective";; esac
        case $rootlogin in Disable) echo 'PermitRootLogin no';; 'Key only') echo 'PermitRootLogin prohibit-password';; Password*) echo 'PermitRootLogin yes';; *) awk '$1=="permitrootlogin"{print "PermitRootLogin "$2}' <<< "$effective";; esac
    } | write_file "$f"
    if ! sshd -t || ! systemctl reload ssh; then undo_file "$f"; fail 'SSH change reverted'; fi
    sshd -T | grep -E '^(port|passwordauthentication|permitrootlogin) '
}
docker_mirror() {
    local f=/etc/docker/daemon.json url=${v[docker_mirror_url]} data='{}'
    [[ ${v[docker_mirror]} != Keep* ]] || return 0
    command -v jq >/dev/null || packages jq
    if [[ -f $f ]]; then data=$(cat "$f"); fi
    if [[ ${v[docker_mirror]} == Direct* ]]; then url=''; fi
    [[ ! $url || $url =~ ^https?://[A-Za-z0-9.:/_~-]+$ ]] || fail 'Invalid registry mirror'
    data=$(jq -ce --arg url "$url" 'if type!="object" then error("invalid daemon configuration") elif $url=="" then del(.["registry-mirrors"]) else .["registry-mirrors"]=[$url] end' <<< "$data")
    printf '%s\n' "$data" | write_file "$f" 600
    if ! dockerd --validate --config-file "$f" || ! systemctl restart docker; then
        undo_file "$f"; systemctl restart docker; fail 'Docker mirror change reverted'
    fi
}
install_engine() {
    local url=https://download.docker.com/linux/$ID key=/etc/apt/keyrings/docker.asc arch pub compose
    proxy_settings Docker
    if [[ ${v[docker_source]} == Official* ]]; then
        if [[ -e /etc/apt/sources.list.d/docker.sources || -e /etc/apt/sources.list.d/docker.list ]]; then
            echo 'Using existing Docker package repository'
            packages docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
        else
        packages ca-certificates curl
        arch=$(dpkg --print-architecture)
        pub=$(curl -fsSL --connect-timeout 12 --max-time 60 "$url/gpg")
        [[ $pub == '-----BEGIN PGP PUBLIC KEY BLOCK-----'* ]] || fail 'Invalid Docker signing key'
        printf '%s\n' "$pub" | write_file "$key"
        printf 'deb [arch=%s signed-by=%s] %s %s stable\n' "$arch" "$key" "$url" "$VERSION_CODENAME" | write_file /etc/apt/sources.list.d/retup-docker.list
        refreshed=0
        packages docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
        fi
    else
        packages docker.io
        if apt-cache show docker-compose-v2 >/dev/null 2>&1; then compose=docker-compose-v2; else compose=docker-compose; fi
        packages "$compose"
    fi
    docker_mirror
    systemctl enable --now docker
    docker version
    docker compose version || docker-compose version
}
project() {
    local n=${v[project_name]} base=${v[deploy_dir]} src=${v[project_path]} op=${v[project_op]} file dir
    local -a dc=(docker compose)
    [[ $n =~ ^[a-z0-9][a-z0-9_-]*$ && $base == /* ]] || fail 'Invalid project name or directory'
    dir=$base/$n
    if [[ $id != m7_1 ]]; then
        [[ ! -e $dir && ! -L $dir ]] || fail 'Destination exists. Use Manage existing project.'
        confirm_change 'Deploy trusted Compose files only. Containers can access the host.'
        mkdir -p "$base"
        case ${v[project_source]} in
            Git*) [[ $src =~ ^https://[^[:space:]]+$ ]] || fail 'Use an HTTPS Git URL'
                  command -v git >/dev/null || packages git
                  git clone --depth 1 -- "$src" "$dir";;
            Local*) [[ $src == /* && -d $src ]] || fail 'Expected an absolute directory'
                    mkdir "$dir"; cp -a -- "$src/." "$dir/";;
            ZIP*) [[ $src == /* && -f $src ]] || fail 'Expected an absolute ZIP path'
                  command -v unzip >/dev/null || packages unzip
                  mkdir "$dir"; unzip -n "$src" -d "$dir";;
        esac
        op=Deploy
    fi
    cd -- "$dir"
    for file in compose.yaml compose.yml docker-compose.yml docker-compose.yaml; do [[ ! -f $file ]] || break; done
    [[ -f $file ]] || fail 'No Compose file at project root'
    if ! docker compose version >/dev/null 2>&1; then dc=(docker-compose); fi
    dc+=(-p "$n" -f "$file")
    "${dc[@]}" config -q
    case $op in
        Status) "${dc[@]}" ps;;
        Start) "${dc[@]}" up -d;;
        Stop) "${dc[@]}" stop;;
        Restart) "${dc[@]}" restart;;
        Update|Deploy) "${dc[@]}" pull; "${dc[@]}" up -d;;
        Logs) "${dc[@]}" logs --tail 100;;
        Remove) confirm_change "Remove containers and networks for $n?"; "${dc[@]}" down;;
    esac
}
web_server() {
    local domain=${v[domain]} target=${v[upstream]} email=${v[email]} f
    [[ $domain =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]+$ && $target =~ ^[a-zA-Z0-9.-]+:[0-9]+$ ]] && port_ok "${target##*:}" || fail 'Invalid domain or upstream'
    if [[ ${v[reverse_proxy]} == Caddy ]]; then
        packages caddy
        f=/etc/caddy/Caddyfile
        if [[ -f $f ]]; then confirm_change "Replace $f with one site for $domain?"; fi
        if [[ ${v[ssl]} == No* ]]; then domain=http://$domain; fi
        [[ -z $email || $email =~ ^[a-zA-Z0-9._+-]+@[A-Za-z0-9.-]+$ ]] || fail 'Invalid email'
        { echo "$domain {"; echo " reverse_proxy $target"; if [[ $email && $domain != http:* ]]; then echo " tls $email"; fi; echo '}'; } | write_file "$f"
        if ! caddy validate --config "$f" || ! systemctl enable --now caddy || ! systemctl reload caddy; then undo_file "$f"; fail 'Caddy file restored'; fi
    else
        packages nginx
        f=/etc/nginx/conf.d/retup-$domain.conf
        if [[ $id != m8_1 ]]; then
            if [[ -e $f ]]; then confirm_change "Replace $f including any existing TLS configuration?"; fi
            printf 'server { listen 80; server_name %s; location / { proxy_pass http://%s; proxy_set_header Host $host; proxy_set_header X-Forwarded-Proto $scheme; } }\n' "$domain" "$target" | write_file "$f"
            if ! nginx -t || ! systemctl enable --now nginx || ! systemctl reload nginx; then undo_file "$f"; fail 'Nginx file restored'; fi
        fi
        if [[ ${v[ssl]} == Automatic* ]]; then packages certbot python3-certbot-nginx; certbot --nginx -d "$domain" ${email:+--email "$email"}; fi
    fi
}
backup_data() {
    local base=${v[backup_target]} scope=${v[backup_scope]} dest vol mount list
    [[ $base == /* && $base != /etc* && $base != /var/lib/docker* ]] || fail 'Choose an absolute backup path outside the source'
    umask 077
    if [[ $id == m9_0 ]]; then
        dest=$base/retup-$stamp
        mkdir -p "$base"; mkdir "$dest"
        echo "Backup directory: $dest"
        if [[ $scope != Docker* ]]; then tar -C / -czpf "$dest/etc.tgz" etc; fi
        if [[ $scope != System* ]]; then
            list=$(docker volume ls -q)
            mkdir "$dest/volumes"
            for vol in $list; do
                local running; running=$(docker ps -q --filter "volume=$vol"); [[ -z $running ]] || fail "Stop containers using $vol before backup"
                mount=$(docker volume inspect -f '{{.Mountpoint}}' "$vol")
                [[ -d $mount && $mount == /* && $mount != / ]] || fail 'Invalid mount'
                tar -C "$mount" -czpf "$dest/volumes/$vol.tgz" .
            done
        fi
    else
        confirm_change 'Extract trusted backups only. Existing system files and volumes will be left intact.'
        dest=/var/backups/retup-restore-$stamp
        mkdir "$dest"
        if [[ $scope != Docker* ]]; then tar -C "$dest" -xzpf "$base/etc.tgz"; fi
        if [[ $scope != System* ]]; then
            [[ -d $base/volumes ]] || fail 'Missing volumes directory'
            for vol in "$base"/volumes/*.tgz; do
                [[ -f $vol ]] || continue
                mkdir "$dest/${vol##*/}.data"
                tar -C "$dest/${vol##*/}.data" -xzpf "$vol"
            done
        fi
        echo "Restored for inspection in $dest"
    fi
}
swap_config() {
    local file=/retup.swap
    [[ ${v[swap]} != Keep* ]] || return 0
    [[ ! -L $file ]] || fail 'Unsafe swap path'
    if [[ ${v[swap]} == Remove ]]; then
        grep -qxF '/retup.swap none swap sw 0 0 # ReTup' /etc/fstab || fail 'No managed swap'
        confirm_change 'Deactivate and delete ReTup swap?'
        save_file /etc/fstab
        swapoff "$file"; sed -i '/^\/retup\.swap none swap sw 0 0 # ReTup$/d' /etc/fstab; rm "$file"
    else
        [[ ! -e $file ]] || fail 'Remove existing ReTup swap first'
        save_file /etc/fstab
        (umask 077; set -C; : > "$file")
        dd if=/dev/zero of="$file" bs=1M count=$((1024 * ${v[swap]%% *})) status=progress
        mkswap "$file"; swapon "$file"
        echo '/retup.swap none swap sw 0 0 # ReTup' >> /etc/fstab
    fi
}
run_task() {
    local refreshed=0 connected=${SSH_CONNECTION##* } stamp snapshot p user action proto port extra u
    local -a args
    export PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
    stamp=$(date +%Y%m%d-%H%M%S)-$BASHPID
    snapshot=/var/backups/retup/$stamp
    case $id in
        m10_0|m2_1) system_info; return;;
        m6_6) docker info; docker ps -a; return;;
    esac
    ((EUID==0)) || fail 'Start ReTup with root privileges for this action.'
    . /etc/os-release
    [[ $ID == ubuntu || $ID == debian ]] || fail 'Only Debian and Ubuntu are supported'
    [[ $VERSION_CODENAME =~ ^[a-z0-9-]+$ ]] || fail 'Cannot determine OS release'
    if [[ $connected ]]; then port_ok "$connected" || fail 'Invalid SSH connection port'; fi
    if [[ ${v[docker_mirror]} && ${v[docker_mirror]} != Keep* ]]; then echo 'Registry changes restart Docker.'; fi
    if [[ $id != m1_1 ]]; then install -d -m 700 "$snapshot"; fi
    if [[ ${v[firewall]} == 'Configure UFW' ]]; then
        read -ra args <<< "${v[ports]}"
        check_ports "${args[@]}" "${v[ssh_port]}"
    fi
    case $id in
        q[0-3])
            proxy_settings APT; configure_sources; upgrade_os; base_tools; set_time; ssh_config; firewall_config
            case $id in q1) install_engine;; q2) install_engine; project;; q3) web_server;; esac;;
        q4) upgrade_os
            case ${v[maintenance]} in
                'APT cache') apt-get clean;;
                'Unused package candidates') apt-get autoremove;;
                'Unused Docker images') docker image prune -a;;
            esac
            system_info;;
        m0_0) upgrade_os;;
        m0_1) base_tools;;
        m0_2) read -ra args <<< "${v[package_names]}"
              for p in "${args[@]}"; do [[ $p =~ ^[a-z0-9][a-z0-9.+-]*[a-z0-9]$ ]] || fail "Invalid package: $p"; done
              packages "${args[@]}";;
        m0_3) if [[ ${v[hostname]} ]]; then hostnamectl set-hostname -- "${v[hostname]}"; fi; set_time;;
        m0_4) swap_config;;
        m1_0|m1_1) configure_sources;;
        m1_2) u=${v[backup_target]}/etc/apt
              [[ $u == /var/backups/retup/* && -d $u ]] || fail 'Select a ReTup snapshot directory'
              confirm_change "Restore APT sources from $u?"
              for p in "$u"/sources.list "$u"/sources.list.d/*.{list,sources} "$u"/retup-mirror; do
                  [[ -f $p ]] || continue
                  write_file "/etc/apt/${p#"$u"/}" < "$p"
              done
              refresh;;
        m2_0) if [[ ${v[dns]} == Custom* ]]; then
                  systemctl is-active --quiet systemd-resolved || fail 'systemd-resolved must be active'
                  [[ ${v[dns_servers]} =~ ^[0-9A-Fa-f.:\ ]+$ ]] || fail 'Invalid DNS address'
                  printf '[Resolve]\nDNS=%s\nDomains=~.\n' "${v[dns_servers]}" | write_file /etc/systemd/resolved.conf.d/90-retup.conf
                  systemctl restart systemd-resolved; resolvectl status
              fi;;
        m3_0) proxy_settings System;;
        m3_1|m3_2) proxy_settings "${v[proxy_target]}";;
        m4_0) ssh_config;;
        m4_1) user=${v[username]}
              [[ $user =~ ^[a-z_][a-z0-9_-]{0,30}$ ]] || fail 'Invalid username'
              if ! id "$user" >/dev/null 2>&1; then adduser "$user"; fi
              if [[ ${v[user_role]} == sudo ]]; then packages sudo; usermod -aG sudo "$user"; else id "$user"; fi;;
        m5_0) firewall_config;;
        m5_1) read -ra args <<< "${v[rule]}"
              if [[ ${args[0]} == delete ]]; then args=("${args[@]:1}"); action=delete; fi
              [[ ${#args[@]} == 2 && ${args[0]} =~ ^(allow|deny)$ ]] || fail 'Use [delete] allow|deny PORT[/tcp|/udp]'
              check_ports "${args[1]}"
              port=${args[1]%/*}
              if [[ $((10#$port)) == "${connected:-22}" || $((10#$port)) == 22 ]]; then
                  [[ ! $action && ${args[0]} == allow ]] || fail 'SSH port protected'
              fi
              ufw ${action:+"$action"} "${args[@]}";;
        m5_2) case ${v[fail2ban]} in Enable) packages fail2ban; systemctl enable --now fail2ban;; Disable) systemctl disable --now fail2ban;; esac
              if [[ ${v[security_updates]} != Keep* ]]; then
                  u=0
                  if [[ ${v[security_updates]} == Enable ]]; then packages unattended-upgrades; u=1; fi
                  printf 'APT::Periodic::Update-Package-Lists "%s";\nAPT::Periodic::Unattended-Upgrade "%s";\n' "$u" "$u" | write_file /etc/apt/apt.conf.d/99retup-upgrades
              fi;;
        m6_0) install_engine;;
        m6_1) docker_mirror;;
        m6_2) docker_mirror; docker pull -- "${v[image]}";;
        m6_3) docker login -- "${v[registry]}";;
        m6_4) [[ ! -e ${v[archive]} && ! -L ${v[archive]} ]] || fail 'Archive exists'; docker image save -o "${v[archive]}" -- "${v[image]}";;
        m6_5) docker image load -i "${v[archive]}";;
        m7_*) project;;
        m8_*) web_server;;
        m9_*) backup_data;;
        *) fail 'Unknown task';;
    esac
}

execute_plan() {
    local reply rc
    printf '\033[?25h\n  %s\n' "${name[$id]}"
    printf '  May modify files, install packages or restart services.\n'
    printf '  Type APPLY to run, or Enter to cancel: '
    IFS= read -r reply
    if [[ $reply == APPLY ]]; then
        printf '\033[?1049l\033[?25h\nReTup | %s\n' "${name[$id]}"
        (
            set -Ee -o pipefail
            trap 'printf "Failed at line %s (exit %s)\n" "$LINENO" "$?" >&2' ERR
            run_task
        )
        rc=$?
        if ((rc)); then printf '\nStopped (exit %s). Earlier steps may have completed.\n' "$rc"
        else printf '\nCompleted.\n'; fi
        printf 'Press Enter to return...'
        read -r reply
        printf '\033[?1049h'
    fi
    printf '\033[?25l'
}
menu 'Main menu' "${home[@]}"
exit 0
