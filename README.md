# cambiar_puerto_ssh.sh
Script para personalizar el puerto ssh de 22 a 49222, para ubuntu 26


Cómo usarlo:
bashsudo bash cambiar_puerto_ssh.sh
Lo que hace el script, paso a paso:

Verifica que se ejecute como root.
Hace un respaldo de /etc/ssh/sshd_config con marca de tiempo antes de tocar nada.
Actualiza la directiva Port — si ya existe (comentada o no), la reemplaza; si no, la agrega.
Abre el puerto en UFW automáticamente si el firewall está activo.
Configura SELinux si está presente (infrecuente en Ubuntu, pero lo maneja).
Valida la sintaxis con sshd -t antes de reiniciar — si hay error, restaura el respaldo automáticamente.
Reinicia el servicio y muestra un resumen con los pasos siguientes.

⚠️ Consejo importante: Antes de cerrar tu sesión actual, abre una nueva terminal y prueba:
bashssh -p 49222 usuario@servidor
Solo elimina la regla del puerto 22 en el firewall cuando confirmes que puedes conectarte por el nuevo puerto.
