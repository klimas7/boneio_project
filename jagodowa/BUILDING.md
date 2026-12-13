# Konfiguracja i kompilacja firmware

Z katalogu repozytorium można uruchomić osobno:

```sh
bash jagodowa/build-firmware.sh config boneIO_32_10.yaml
bash jagodowa/build-firmware.sh clean boneIO_32_10.yaml
bash jagodowa/build-firmware.sh compile boneIO_32_10.yaml
bash jagodowa/build-firmware.sh install boneIO_32_10.yaml
```

Tak samo można użyć `boneIO_dl_01.yaml` i `boneIO_dl_02.yaml`. Dotychczasowe
wywołanie bez polecenia nadal oznacza `compile`.

`config` sprawdza konfigurację, również przy niezatwierdzonych zmianach;
w takim przypadku zamiast hasha pokazuje `UNVERIFIED`. `clean` usuwa
artefakty kompilacji wybranej konfiguracji ESPHome i może być uruchomiony
niezależnie od stanu repozytorium. Konfiguracje o tej samej nazwie urządzenia
mogą korzystać z tych samych artefaktów.

Przed `compile` skrypt sprawdza zmiany śledzone i nieignorowane pliki nieśledzone, a następnie
kompiluje konfigurację ze skróconym hashem `HEAD` (co najmniej 7 znaków;
Git wydłuża skrót, jeśli to konieczne do jego jednoznaczności). Pełny hash
jest używany do kontroli zmian w trakcie kompilacji. Jeśli stan repozytorium
się zmieni, skrypt zgłasza błąd; takiego wyniku nie należy używać.
Wyniki ESPHome w `jagodowa/.esphome/` są ignorowane przez Git.

`install` wgrywa wyłącznie przez sieć. Adres IP i oczekiwany numer `Serial No.`
dla każdej konfiguracji ustawia się osobno na każdej gałęzi na początku
`build-firmware.sh`. `dl_02` nie ma jeszcze skonfigurowanego celu.
Skrypt dwukrotnie sprawdza `Serial No.` przez serwer WWW urządzenia: przed
kompilacją i po niej, bezpośrednio przed wgraniem. Jeśli cel jest nieznany,
niedostępny albo numer się nie zgadza, instalacja zostaje przerwana. Port WWW
używany do sprawdzenia ustawia się w skrypcie (domyślnie 80). Do kontroli
wymagane są `curl` i `jq`.

Kontrola numeru pomaga uniknąć przypadkowego wgrania do innego sterownika,
ale odpowiedź serwera WWW nie jest uwierzytelnionym dowodem tożsamości.
Przy braku dostępu do serwera WWW `install` nie będzie działać, nawet gdy OTA
jest dostępne.
W czasie instalacji nie uruchamiaj równolegle innej kompilacji dla tej samej
nazwy urządzenia, także z panelu ESPHome: mogłaby nadpisać pliki do wgrania.
`install` nie uruchamia logów po wgraniu; użyj panelu lub `esphome logs`.

Urządzenie publikuje hash w encji diagnostycznej **Git commit firmware** i w
logu startowym. Bezpośrednie uruchomienie ESPHome omija kontrolę skryptu i
domyślnie ustawia `UNVERIFIED`, a nie hash. Hash identyfikuje commit
repozytorium w chwili kompilacji, ale nie gwarantuje identyczności zewnętrznych zależności,
wersji narzędzi ani ignorowanych plików, np. `secrets.yaml`.
