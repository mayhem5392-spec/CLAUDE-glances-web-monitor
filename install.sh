#!/bin/bash
set -e

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}=== Установка Glances Web Monitor ===${NC}\n"

# Проверка root
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Запустите скрипт с правами root (sudo)${NC}"
    exit 1
fi

# Запрос параметров
read -p "Введите домен (например, htop.example.com): " DOMAIN
read -p "Введите email для SSL сертификата: " EMAIL
read -p "Введите логин для веб-доступа [admin]: " USERNAME
USERNAME=${USERNAME:-admin}
read -sp "Введите пароль для веб-доступа: " PASSWORD
echo

if [ -z "$DOMAIN" ] || [ -z "$EMAIL" ] || [ -z "$PASSWORD" ]; then
    echo -e "${RED}Все поля обязательны!${NC}"
    exit 1
fi

echo -e "\n${GREEN}1. Установка зависимостей...${NC}"
apt update
apt install -y pipx apache2-utils certbot nginx

echo -e "${GREEN}2. Добавление pipx в PATH...${NC}"
pipx ensurepath
export PATH="$HOME/.local/bin:$PATH"

echo -e "${GREEN}3. Установка Glances...${NC}"
pipx install 'glances[web]'
pipx inject glances bottle

echo -e "${GREEN}4. Создание конфигурации Glances...${NC}"
mkdir -p ~/.config/glances
cp config/glances.conf ~/.config/glances/

echo -e "${GREEN}5. Создание systemd сервиса...${NC}"
cp config/glances.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable glances
systemctl start glances

echo -e "${GREEN}6. Настройка Nginx...${NC}"
# Создаём конфиг Nginx с подстановкой домена
sed "s/htop.a1n8n.ru/$DOMAIN/g" config/nginx-site.conf > /etc/nginx/sites-available/$DOMAIN
ln -sf /etc/nginx/sites-available/$DOMAIN /etc/nginx/sites-enabled/

echo -e "${GREEN}7. Создание пароля для веб-доступа...${NC}"
htpasswd -cb /etc/nginx/.htpasswd_glances "$USERNAME" "$PASSWORD"

echo -e "${GREEN}8. Проверка конфигурации Nginx...${NC}"
nginx -t

echo -e "${GREEN}9. Запуск Nginx...${NC}"
systemctl enable nginx
systemctl start nginx || systemctl reload nginx

echo -e "${GREEN}10. Получение SSL сертификата...${NC}"
echo -e "${YELLOW}Добавьте TXT запись в DNS для домена $DOMAIN:${NC}"
echo -e "${YELLOW}Запускаем certbot...${NC}"
certbot certonly --manual --preferred-challenges dns -d "$DOMAIN" --email "$EMAIL" --agree-tos --no-eff-email || {
    echo -e "${RED}Ошибка получения сертификата. Убедитесь что DNS настроен.${NC}"
    exit 1
}

echo -e "${GREEN}11. Обновление Nginx конфига с SSL...${NC}"
# Добавляем SSL секцию в конфиг
cat > /etc/nginx/sites-available/$DOMAIN <<EOF
server {
    listen 443 ssl http2;
    server_name $DOMAIN;

    ssl_certificate /etc/letsencrypt/live/$DOMAIN/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;
    ssl_prefer_server_ciphers on;

    location / {
        proxy_pass http://127.0.0.1:61208;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;

        auth_basic "System Monitor";
        auth_basic_user_file /etc/nginx/.htpasswd_glances;
    }
}
EOF

nginx -t && systemctl reload nginx

echo -e "\n${GREEN}=== Установка завершена! ===${NC}"
echo -e "${GREEN}URL: https://$DOMAIN${NC}"
echo -e "${GREEN}Логин: $USERNAME${NC}"
echo -e "${GREEN}Пароль: ******${NC}"
echo -e "\n${YELLOW}Полезные команды:${NC}"
echo "sudo systemctl restart glances    # Перезапуск Glances"
echo "sudo journalctl -u glances -f     # Логи Glances"
echo "sudo systemctl status glances     # Статус сервиса"
