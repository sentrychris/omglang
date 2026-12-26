<!-- Translated from English page 6cd4b5ca. -->

# Memorias USB

Abre, expulsa, borra y cifra las memorias USB que están conectadas.

Elija una en la lista y pulse uno de los botones de debajo:

- **Mostrar los archivos**: abre la memoria en [Archivos](files.md)
- **Expulsar**: escribe todo y dice cuándo se puede sacar la memoria, o que un programa todavía
  la usa
- **Abrir…**: para una memoria cifrada, después de su contraseña. Si la cifró Windows
  (BitLocker), también la abre su clave de recuperación, y sus archivos solo se pueden leer
- **Contraseña…**: le da otra contraseña a una memoria cifrada
- **Borrar…**: deja la memoria como nueva. **Todo lo que hay en ella se pierde.** Pregunta por
  un nombre y por el formato

El formato es FAT32 o exFAT. Todos los dispositivos saben leer FAT32, pero un archivo puede
tener 4 GB como mucho. exFAT admite archivos de cualquier tamaño, y los dispositivos antiguos
no lo conocen.

Con «Cifrarla con una contraseña» nadie puede leer la memoria sin saber la contraseña. OMG OS y
Linux pueden abrirla, Windows no. **Si olvida la contraseña, los archivos se pierden.**

Borrar no quita los archivos antiguos, solo lo que dice dónde están. Alguien con las
herramientas adecuadas puede encontrarlos, a no ser que la memoria ya estuviera cifrada.

En el terminal, [omg-sticks](../commands/omg-sticks.md) hace lo mismo.
