# Kompilacja firmware

Po zatwierdzeniu zmian uruchom z katalogu repozytorium:

```sh
bash jagodowa/build-firmware.sh boneIO_32_10.yaml
bash jagodowa/build-firmware.sh boneIO_dl_01.yaml
bash jagodowa/build-firmware.sh boneIO_dl_02.yaml
```

Skrypt sprawdza zmiany śledzone i nieignorowane pliki nieśledzone, a następnie
kompiluje konfigurację ze skróconym hashem `HEAD` (co najmniej 7 znaków;
Git wydłuża skrót, jeśli to konieczne do jego jednoznaczności). Pełny hash
jest używany do kontroli zmian w trakcie kompilacji. Jeśli stan repozytorium
się zmieni, skrypt zgłasza błąd; takiego wyniku nie należy używać.
Wyniki ESPHome w `jagodowa/.esphome/` są ignorowane przez Git.

Urządzenie publikuje hash w encji diagnostycznej **Git commit firmware** i w
logu startowym. Bezpośrednie uruchomienie ESPHome omija kontrolę skryptu i
domyślnie ustawia `UNVERIFIED`, a nie hash. Hash identyfikuje commit
repozytorium w chwili kompilacji, ale nie gwarantuje identyczności zewnętrznych zależności,
wersji narzędzi ani ignorowanych plików, np. `secrets.yaml`.
