# Glances Web Monitor

Автоматическая установка Glances с веб-интерфейсом, HTTPS и базовой авторизацией.

## Возможности

- Веб-интерфейс для мониторинга системы
- HTTPS с автоматическим SSL сертификатом (Let's Encrypt)
- Базовая HTTP авторизация для защиты доступа
- Автозапуск при перезагрузке сервера
- Оптимизированное потребление ресурсов (~50MB RAM)
- Обновление данных каждые 2 секунды

## Что отображается

- CPU загрузка
- RAM/Swap использование
- Сеть (Rx/Tx)
- Файловые системы
- Топ процессов по CPU

## Требования

- Ubuntu 20.04+ (или Debian-based дистрибутив)
- Root доступ
- Настроенная A-запись в DNS для вашего домена

## Быстрая установка

```bash
# Клонируем репозиторий
git clone https://github.com/YOUR_USERNAME/glances-web-monitor.git
cd glances-web-monitor

# Запускаем установку
sudo ./install.sh
```

Скрипт попросит ввести:
- Домен (например, `monitor.example.com`)
- Email для SSL сертификата
- Логин для веб-доступа (по умолчанию: `admin`)
- Пароль для веб-доступа

## Установка SSL сертификата

Скрипт использует DNS challenge для получения SSL сертификата. Вам нужно будет:

1. Добавить TXT запись в DNS (скрипт покажет значение)
2. Подождать 1-2 минуты пока DNS обновится
3. Нажать Enter для продолжения

## После установки

Glances будет доступен по адресу: `https://your-domain.com`

Используйте логин и пароль, которые указали при установке.

## Управление

```bash
# Перезапуск Glances
sudo systemctl restart glances

# Просмотр логов
sudo journalctl -u glances -f

# Проверка статуса
sudo systemctl status glances nginx

# Изменить пароль
sudo htpasswd /etc/nginx/.htpasswd_glances admin
```

## Структура проекта

```
glances-web-monitor/
├── install.sh              # Скрипт автоматической установки
├── README.md              # Документация
└── config/
    ├── glances.service    # Systemd сервис для Glances
    ├── glances.conf       # Конфигурация Glances (оптимизация)
    └── nginx-site.conf    # Шаблон конфигурации Nginx
```

## Потребление ресурсов

- **Glances**: ~50MB RAM
- **Nginx**: ~5MB RAM
- **CPU**: <1% в idle

## Обновление SSL сертификата

Сертификат Let's Encrypt действителен 90 дней. Для ручного обновления:

```bash
sudo certbot renew
sudo systemctl reload nginx
```

**Примечание**: Автоматическое обновление через DNS challenge требует дополнительной настройки с API вашего DNS провайдера.

## Удаление

```bash
sudo systemctl stop glances nginx
sudo systemctl disable glances
sudo rm /etc/systemd/system/glances.service
sudo rm /etc/nginx/sites-enabled/your-domain
sudo rm -rf ~/.local/share/pipx/venvs/glances
```

## Поддержка

Для вопросов и issue используйте GitHub Issues.

## Лицензия

MIT
