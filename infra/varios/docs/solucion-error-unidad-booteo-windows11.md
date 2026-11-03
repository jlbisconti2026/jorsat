# Indice

1. [1. Cambiar el orden de arranque (Boot Order) en la BIOS/UEFI](#1-cambiar-el-orden-de-arranque-boot-order-en-la-biosuefi)
2. [2. Reparar el inicio si el disco no arranca](#2-reparar-el-inicio-si-el-disco-no-arranca)
3. [3. Verificar el estado del disco y la pila de la placa madre](#3-verificar-el-estado-del-disco-y-la-pila-de-la-placa-madre)

## 1. Cambiar el orden de arranque (Boot Order) en la BIOS/UEFI

Encendé la PC e ingresá a la BIOS/UEFI presionando repetidamente la tecla correspondiente (usualmente F2, Del/Supr, F12 o F10 apenas da video).

Buscá la pestaña o sección llamada Boot, Boot Order o Boot Priority.

Asegurate de que la primera opción de arranque sea Windows Boot Manager (asociado al disco donde tenés Windows 11) o directamente el disco SSD/NVMe del sistema.

Guardá los cambios (generalmente con F10) y reiniciá.

## 2. Reparar el inicio si el disco no arranca

Si la BIOS vuelve a desconfigurarse o el disco del sistema no levanta automáticamente, podés reparar los archivos de arranque desde un medio de instalación o consola de recuperación:

Ingresá a las Opciones avanzadas de recuperación de Windows (o iniciá desde un pendrive de instalación de Windows 11 y elegí Reparar el equipo).

Seleccioná Solucionar problemas > Símbolo del sistema.

Ejecutá los siguientes comandos para reconstruir el registro de arranque:

DOS
bootrec /fixmbr
bootrec /fixboot
bootrec /rebuildbcd
