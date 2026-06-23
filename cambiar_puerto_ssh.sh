#!/usr/bin/env bash
# =============================================================
# Cambiar puerto SSH de 22 a 49222 — Ubuntu
# Uso: sudo bash cambiar_puerto_ssh.sh
# =============================================================

set -euo pipefail

NUEVO_PUERTO=49222
SSHD_CONFIG="/etc/ssh/sshd_config"
BACKUP="${SSHD_CONFIG}.bak.$(date +%Y%m%d_%H%M%S)"

# ── 1. Verificar privilegios ──────────────────────────────────
if [[ $EUID -ne 0 ]]; then
  echo "❌  Ejecuta el script como root: sudo bash $0"
  exit 1
fi

echo "🔧  Iniciando cambio de puerto SSH → ${NUEVO_PUERTO}"

# ── 2. Hacer respaldo del archivo de configuración ───────────
cp "${SSHD_CONFIG}" "${BACKUP}"
echo "✅  Respaldo creado en: ${BACKUP}"

# ── 3. Actualizar (o agregar) la directiva Port ───────────────
if grep -qE "^#?Port\s+" "${SSHD_CONFIG}"; then
  # Reemplaza cualquier línea "Port xxxx" (comentada o no)
  sed -i -E "s/^#?Port\s+[0-9]+/Port ${NUEVO_PUERTO}/" "${SSHD_CONFIG}"
  echo "✅  Directiva Port actualizada a ${NUEVO_PUERTO}"
else
  # No existe la línea; la agrega al inicio del archivo
  sed -i "1s/^/Port ${NUEVO_PUERTO}\n/" "${SSHD_CONFIG}"
  echo "✅  Directiva Port agregada: ${NUEVO_PUERTO}"
fi

# ── 4. Verificar que el cambio quedó aplicado ────────────────
echo ""
echo "── Verificando configuración ────────────────────────────"
grep -E "^Port\s+" "${SSHD_CONFIG}"

# ── 5. Abrir el nuevo puerto en UFW (si está activo) ─────────
if command -v ufw &>/dev/null && ufw status | grep -q "Status: active"; then
  echo ""
  echo "── Configurando UFW ─────────────────────────────────────"
  ufw allow "${NUEVO_PUERTO}/tcp" comment "SSH personalizado"
  echo "✅  Puerto ${NUEVO_PUERTO}/tcp permitido en UFW"
  echo "⚠️   Recuerda eliminar la regla del puerto 22 cuando confirmes"
  echo "     que el nuevo puerto funciona:"
  echo "       sudo ufw delete allow 22/tcp"
  echo "       sudo ufw delete allow ssh"
else
  echo ""
  echo "ℹ️   UFW no está activo. Si usas otro firewall (iptables, nftables)"
  echo "     agrega manualmente una regla para el puerto ${NUEVO_PUERTO}/tcp."
fi

# ── 6. Configurar SELinux (si está presente) ─────────────────
if command -v semanage &>/dev/null; then
  echo ""
  echo "── Configurando SELinux ─────────────────────────────────"
  semanage port -a -t ssh_port_t -p tcp "${NUEVO_PUERTO}" 2>/dev/null \
    || semanage port -m -t ssh_port_t -p tcp "${NUEVO_PUERTO}"
  echo "✅  Puerto ${NUEVO_PUERTO} habilitado en SELinux"
fi

# ── 7. Validar sintaxis y reiniciar el servicio ───────────────
echo ""
echo "── Validando configuración de sshd ──────────────────────"
if sshd -t; then
  echo "✅  Sintaxis correcta"
  systemctl restart ssh 2>/dev/null || systemctl restart sshd
  echo "✅  Servicio SSH reiniciado"
else
  echo "❌  Error en la configuración. Restaurando respaldo..."
  cp "${BACKUP}" "${SSHD_CONFIG}"
  echo "✅  Respaldo restaurado. No se reinició el servicio."
  exit 1
fi

# ── 8. Resumen final ──────────────────────────────────────────
echo ""
echo "════════════════════════════════════════════════════════"
echo "  ✅  Puerto SSH cambiado a ${NUEVO_PUERTO}"
echo ""
echo "  Próximos pasos:"
echo "  1. Abre una NUEVA terminal y prueba la conexión:"
echo "       ssh -p ${NUEVO_PUERTO} usuario@servidor"
echo "  2. Confirma que funciona ANTES de cerrar la sesión actual."
echo "  3. Si usas UFW, elimina la regla del puerto 22:"
echo "       sudo ufw delete allow 22/tcp"
echo "       sudo ufw delete allow ssh"
echo "════════════════════════════════════════════════════════"
