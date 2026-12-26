<!-- Translated from English page 87373059. -->

# Mensen en wachtwoorden

Meer mensen kunnen de computer gebruiken, ieder met eigen bestanden, instellingen en
programma’s.

De eerste maakt u aan als het systeem voor het eerst start. Die mag het systeem veranderen.
Anderen voegt u toe op de pagina ‘Mensen’ van de [instellingen](../programs/settings.md),
waar u ook zegt wie dat nog meer mag.

- Niemand kan de bestanden van de anderen lezen, tenzij zij het toestaan: zie
  [chmod](../commands/chmod.md).
- Uw wachtwoord verandert u op dezelfde pagina, of met [passwd](../commands/passwd.md).
- Een computer met één persoon zonder wachtwoord start zonder iets te vragen.
- De logotoets en `L` vergrendelen het scherm. Na tien minuten gebeurt dat vanzelf, als u
  een wachtwoord hebt.

## Voor het hele systeem

Het systeem installeren, diensten en de bestanden van anderen: daarvoor zijn meer rechten
nodig dan u bij het dagelijks werk hebt. Programma’s vragen dan om **uw** wachtwoord, en dat
geldt alleen voor die ene keer. In de terminal doet de opdracht
[admin](../commands/admin.md) dat:

    admin service restart sound

Typ uw wachtwoord alleen als u net om iets hebt gevraagd dat het nodig heeft.

## Een vergeten wachtwoord

Iemand die het systeem mag veranderen, kan u een nieuw geven, op de pagina ‘Mensen’. Is er
niemand anders, dan zijn de bestanden op de schijf alleen vanuit een ander systeem te
bereiken: vanaf het aanmeldscherm is er geen weg om het wachtwoord heen.
