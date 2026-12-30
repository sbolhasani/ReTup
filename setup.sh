#!/bin/bash
# Interactive prototype. Requires Bash 4.2+ and an ANSI terminal. No external commands.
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
field_def proxy_url 'Proxy endpoint' '' '' 'Example: http://proxy.example:3128; do not enter secrets in this prototype.'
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
field_def archive 'Archive path' '' '' 'Local path; no file is read or written in this UI.'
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
    printf '\033[H\033[2J\033[1;36m  LINUX SERVER TOOLKIT\033[0m     \033[33mPREVIEW ONLY\033[0m\n'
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
        repository_url) [[ ${v[repository]} == 'Custom URL' ]];;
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
        printf '\n  No commands executed. No changes made.\n  Up/Down Scroll   Enter Done   Esc Back\n'
        read_key
        case $key in enter) return 0;; back) return 1;; *) navigate;; esac
    done
}
configure() {
    local id=$1 pos=0 first=0 count i k item value error='' j delta line
    local -A v=()
    local -a keys choices plan stages
    for k in ${fields[$id]}; do v[$k]=${defaults[$k]}; done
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
menu 'Main menu' "${home[@]}"
exit 0
