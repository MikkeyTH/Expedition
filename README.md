# Expedition
Проект fantasy RPG для Android.

- [Инструкции агенту](AGENTS.md)
- [Дизайн](docs/DESIGN.md)
- [Дорожная карта](docs/ROADMAP.md)
- [Текущее состояние](STATUS.md)
- [Памятка по работе с агентом](docs/AGENT_GUIDE.md)

## Запуск браузерного прототипа

Из корня проекта:

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory web
```

Откройте <http://127.0.0.1:8000/>. Для проверки с телефона в общей доверенной Wi‑Fi сети подставьте локальный IP компьютера вместо `127.0.0.1` в команде и в адресе. Сервер обслуживает только каталог `web/`.

## Godot и Android

Импортируйте `godot/project.godot` в Godot 4. Для Android настройте SDK, JDK и шаблоны экспорта той же версии, что и движок, затем запустите `bash godot/build_android.sh` из корня проекта.
