<!-- Translated from English page 98553190. -->

# El terminal

Una ventana en la que se escriben órdenes, y el equipo contesta con letras.

Abra «Terminal» en el lanzador. La línea que le espera termina en `$`. Escriba esto y pulse
`Enter`:

    ls

Esos son los nombres de sus archivos. Una orden es una palabra, y lo que va detrás dice más:
`ls -l Pictures` muestra la carpeta Pictures con tamaños y fechas.

## Las diez primeras

- [ls](../commands/ls.md): qué hay en una carpeta
- [cd](../commands/sh.md): entra en una carpeta: `cd Pictures`, `cd ..` para salir, `cd` a
  la carpeta personal
- [pwd](../commands/pwd.md): dónde está
- [cat](../commands/cat.md), [less](../commands/less.md): muestra un texto; en less, `q`
  termina
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): copia, mueve,
  borra; aquí no hay papelera
- [mkdir](../commands/mkdir.md): crea una carpeta
- [grep](../commands/grep.md): las líneas que contienen una palabra
- [nano](../commands/nano.md): cambia un texto, aquí mismo; también está [vi](../commands/vi.md)
- [man](../commands/man.md): la página de una orden: `man cp`

## Escribir menos

- `Tab` completa un nombre, y dos veces muestra lo que es posible
- `Up` trae la orden anterior, `Ctrl+R` busca una más antigua
- `!!` vale por la última orden: `admin !!` la ejecuta otra vez como administrador
- `*` vale por cualquier conjunto de letras: `ls *.jpg`
- Se pueden arrastrar archivos desde el programa Archivos al terminal

Un nombre con un espacio necesita comillas: `cat "my letter.txt"`.

## Parar algo

- `Ctrl+C` termina el programa que está en marcha
- `Ctrl+Z` lo detiene; `fg` lo continúa, `bg` también, pero en segundo plano
- `Ctrl+D` en una línea vacía sale

## Combinar órdenes

Lo que escribe una orden puede leerlo la siguiente, con `|` en medio. Los cinco archivos más
grandes de una carpeta:

    du -a Pictures | sort -n -r | head -n 5

Y `>` lo escribe en un archivo:

    ls -l > list.txt

Lo que había en `list.txt` desaparece entonces; `>>` escribe al final.

## Una orden propia

Escriba las líneas en un archivo, por ejemplo `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

y conviértalo en un programa:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) tiene todo el lenguaje en resumen.
