# Lime Linux

Дистрибутив на базе Arch: свои пакеты (`lime-release`, `lime-desktop`, `lime-live`),
свой установщик `lime-install`, KDE Plasma с верхней панелью и доком, Firefox.

## Сборка ISO

1. Создай на GitHub пустой репозиторий.
2. В распакованной папке выполни:

       git init -b main
       git add .
       git commit -m "Lime Linux 1.0"
       git remote add origin https://github.com/ИМЯ/lime-linux.git
       git push -u origin main

3. Вкладка Actions → Build Lime Linux. После сборки скачай артефакт `lime-linux-iso`.

## Запуск

VirtualBox: тип Arch Linux (64-bit), от 4 ГБ RAM, диск от 30 ГБ, выбрать ISO.
Secure Boot должен быть выключен.

Live-система стартует сразу в рабочий стол. Установка на диск: значок
«Установить Lime Linux». Установщик стирает выбранный диск целиком.
