#!/bin/bash

# ==========================================
# KALI NETWORK ULTIMATE HUD TOOL
# Autor: BLEXS | Version: 4.0 (Emoji Edition)
# ==========================================

# --- CONFIGURACIÓN VISUAL ---
# Colores (Estilo Neón)
BOLD='\033[1m'
RED='\033[1;31m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
BLUE='\033[1;34m'
PURPLE='\033[1;35m'
CYAN='\033[1;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Emojis e Iconos
E_TITLE="⚡💀⚡"
E_WIFI="📡"
E_LINK="🔗"
E_MODE="🎯"
E_IP="🌐"
E_MAC="🏷️ "
E_MONITOR="🕵️‍♂️"
E_MANAGED="🌍"
E_WAIT="⏳"
E_OK="✅"
E_ERROR="❌"
E_TOOLS="🛠️ "
E_RESCUE="🚑"
E_RELOAD="🔄"
E_MAGIC="✨"
E_EXIT="🚪"
BORDER="══════════════════════════════════════════════"

# Verificar root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}${E_ERROR} ¡ALTO! Necesitas poderes de root (sudo).${NC}"
    exit 1
fi

# ==========================================
# DETECCIÓN INTELIGENTE
# ==========================================
detect_interface() {
    # Detectamos interfaces usando iw dev
    mapfile -t interfaces < <(iw dev | awk '$1=="Interface"{print $2}')
    
    if [ ${#interfaces[@]} -eq 0 ]; then
        clear
        echo -e "${RED}${E_ERROR} CRÍTICO: No se detectaron tarjetas Wi-Fi.${NC}"
        echo -e "${YELLOW}Tip: Conecta tu adaptador USB o verifica los drivers.${NC}"
        exit 1
    elif [ ${#interfaces[@]} -eq 1 ]; then
        IFACE=${interfaces[0]}
    else
        clear
        echo -e "${PURPLE}${BORDER}${NC}"
        echo -e "${CYAN}${E_WIFI} Múltiples interfaces detectadas:${NC}"
        echo -e "${PURPLE}${BORDER}${NC}"
        i=0
        for iface in "${interfaces[@]}"; do
            DRIVER=$(ethtool -i "$iface" 2>/dev/null | grep driver | awk '{print $2}')
            echo -e "  [${WHITE}$i${NC}] ${GREEN}$iface${NC} ${YELLOW}($DRIVER)${NC}"
            ((i++))
        done
        echo ""
        read -p "  >> Selecciona el ID [0-$((${#interfaces[@]}-1))]: " selection
        if [[ "$selection" =~ ^[0-9]+$ ]] && [ "$selection" -lt "${#interfaces[@]}" ]; then
            IFACE=${interfaces[$selection]}
        else
            IFACE=${interfaces[0]}
            echo -e "${YELLOW}${E_WAIT} Selección inválida. Usando $IFACE por defecto.${NC}"
            sleep 1
        fi
    fi
}

# ==========================================
# FUNCIONES VISUALES
# ==========================================
loading_bar() {
    local duration=${1:-1.5}
    local steps=10
    local step_duration=$(echo "$duration / $steps" | bc -l)
    echo -ne "  ${E_WAIT} Procesando: ["
    for i in $(seq 1 $steps); do
        echo -ne "▓"
        sleep "$step_duration"
    done
    echo -e "] ${E_OK}"
}

# ==========================================
# ACCIONES DE RED
# ==========================================
restart_manager() {
    echo -e "\n${CYAN}${E_RELOAD} Reiniciando NetworkManager...${NC}"
    service NetworkManager restart
    loading_bar 2
}

toggle_monitor() {
    echo -e "\n${RED}${E_MONITOR} Activando MODO MONITOR (Stealth)...${NC}"
    echo -e "${YELLOW}  -> Matando procesos conflictivos...${NC}"
    airmon-ng check kill > /dev/null 2>&1
    ip link set "$IFACE" down
    iwconfig "$IFACE" mode monitor
    ip link set "$IFACE" up
    loading_bar 1.5
    echo -e "${GREEN}${E_OK} ¡Interfaz lista para auditoría!${NC}"
    sleep 1
}

toggle_managed() {
    echo -e "\n${BLUE}${E_MANAGED} Restaurando MODO MANAGED (Internet)...${NC}"
    ip link set "$IFACE" down
    iwconfig "$IFACE" mode managed
    ip link set "$IFACE" up
    echo -e "${YELLOW}  -> Reactivando servicios de conectividad...${NC}"
    service NetworkManager restart
    loading_bar 3
    echo -e "${GREEN}${E_OK} ¡Conectividad restaurada!${NC}"
    sleep 1
}

emergency_fix() {
    echo -e "\n${RED}${E_RESCUE} [!!!] INICIANDO PROTOCOLO DE EMERGENCIA [!!!]${NC}"
    echo -e "${YELLOW}  1. Desbloqueando RF-Kill (Hardware/Software)...${NC}"
    rfkill unblock all
    echo -e "${YELLOW}  2. Forzando bajada de interfaz...${NC}"
    ip link set "$IFACE" down >/dev/null 2>&1
    echo -e "${YELLOW}  3. Reseteando driver a valores de fábrica...${NC}"
    iwconfig "$IFACE" mode managed >/dev/null 2>&1
    echo -e "${YELLOW}  4. Levantando interfaz y stack de red...${NC}"
    ip link set "$IFACE" up
    systemctl restart networking
    systemctl restart NetworkManager
    loading_bar 4
    echo -e "\n${GREEN}${E_MAGIC} ¡Sistema de red reseteado completamente!${NC}"
    read -p "Presiona Enter para continuar..."
}

change_mac_random() {
    echo -e "\n${PURPLE}${E_MAC} Cambiando dirección MAC a RANDOM...${NC}"
    ip link set "$IFACE" down
    local MAC_OUT=$(macchanger -r "$IFACE" 2>/dev/null)
    ip link set "$IFACE" up
    loading_bar 1
    local NEW_MAC=$(echo "$MAC_OUT" | grep "New" | awk '{print $3}')
    echo -e "${GREEN}${E_OK} Nueva identidad: $NEW_MAC${NC}"
    sleep 1.5
}

# ==========================================
# EL HUD PRINCIPAL
# ==========================================
print_hud() {
    # Recolección de datos en tiempo real
    local CUR_MODE=$(iwconfig "$IFACE" 2>/dev/null | grep "Mode:" | awk '{print $4}' | cut -d: -f2)
    local CUR_STATE=$(ip link show "$IFACE" | grep "state" | awk '{print $9}')
    local CUR_MAC=$(macchanger -s "$IFACE" 2>/dev/null | grep "Current" | awk '{print $3}')
    local CUR_IP=$(ip -4 addr show "$IFACE" 2>/dev/null | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | head -n 1)
    local DRIVER_INFO=$(ethtool -i "$IFACE" 2>/dev/null | grep driver | awk '{print $2}')

    # Lógica visual para el HUD
    if [ -z "$CUR_IP" ]; then CUR_IP="${YELLOW}Desconectado / Sin IP${NC}"; else CUR_IP="${GREEN}$CUR_IP${NC}"; fi
    [ -z "$CUR_MAC" ] && CUR_MAC="Desconocida"
    [ -z "$CUR_MODE" ] && CUR_MODE="Desconocido"

    if [ "$CUR_MODE" == "Monitor" ]; then
        MODE_MSG="${RED}${BOLD}MONITOR / INYECCIÓN${NC}"
        MODE_ICO="$E_MONITOR"
        HUD_COLOR="$RED"
    else
        MODE_MSG="${BLUE}${BOLD}MANAGED / INTERNET${NC}"
        MODE_ICO="$E_MANAGED"
        HUD_COLOR="$BLUE"
    fi

    if [ "$CUR_STATE" == "UP" ]; then STATE_MSG="${GREEN}${BOLD}ACTIVA (UP)${NC}"; else STATE_MSG="${RED}${BOLD}INACTIVA (DOWN)${NC}"; fi

    # Dibujar el HUD
    clear
    echo -e "${HUD_COLOR}╔$BORDER╗${NC}"
    echo -e "${HUD_COLOR}║${NC}   ${E_TITLE} ${BOLD}NET-CONTROL CENTER${NC} | Kali Linux    ${HUD_COLOR}║${NC}"
    echo -e "${HUD_COLOR}╠$BORDER╣${NC}"
    echo -e "${HUD_COLOR}║${NC} ${E_WIFI} Interfaz : ${WHITE}${BOLD}$IFACE${NC} ${CYAN}($DRIVER_INFO)${NC}"
    echo -e "${HUD_COLOR}║${NC} ${E_LINK} Estado   : $STATE_MSG"
    echo -e "${HUD_COLOR}║${NC} ${E_MODE} Modo     : $MODE_ICO $MODE_MSG"
    echo -e "${HUD_COLOR}║${NC} ${E_MAC} MAC Addr : ${PURPLE}$CUR_MAC${NC}"
    echo -e "${HUD_COLOR}║${NC} ${E_IP} IP Local : $CUR_IP"
    echo -e "${HUD_COLOR}╚$BORDER╝${NC}"
    echo ""
}

# ==========================================
# BUCLE PRINCIPAL DEL MENÚ
# ==========================================
detect_interface

while true; do
    print_hud
    
    echo -e "${WHITE}${BOLD}  OPCIONES DE CONTROL:${NC}"
    echo -e "  ${RED}[1]${NC} ${E_MONITOR} Activar Modo MONITOR ${RED}(Ataque/Auditoría)${NC}"
    echo -e "  ${BLUE}[2]${NC} ${E_MANAGED} Activar Modo MANAGED ${BLUE}(Uso Normal)${NC}"
    echo -e "  ${CYAN}[3]${NC} ${E_RELOAD} Reiniciar solo NetworkManager UI"
    echo -e "  ${PURPLE}[4]${NC} ${E_MAC} Cambiar MAC Address (Randomize)"
    echo -e ""
    echo -e "${WHITE}${BOLD}  ZONA DE PELIGRO:${NC}"
    echo -e "  ${YELLOW}[5]${NC} ${E_RESCUE} ${BOLD}RESCATE TOTAL (Reparar Conflictos/Bloqueos)${NC}"
    echo -e "  ${WHITE}[6]${NC} ${E_TOOLS} Cambiar interfaz seleccionada"
    echo -e ""
    echo -e "  ${WHITE}[0]${NC} ${E_EXIT} Salir"
    echo ""
    echo -ne "${BLUE}${BOLD}  >> Selecciona una opción:${NC} "
    read opt

    case $opt in
        1) toggle_monitor ;;
        2) toggle_managed ;;
        3) restart_manager ;;
        4) change_mac_random ;;
        5) emergency_fix ;;
        6) detect_interface ;;
        0) echo -e "\n${GREEN}¡Hasta luego, hacker!${NC} ${E_TITLE}"; exit 0 ;;
        *) echo -e "\n${RED}${E_ERROR} Opción no válida.${NC}"; sleep 0.5 ;;
    esac
done
