#!/bin/bash

# 1. Получаем текущую дату и время (например: 20260607_143000)
current_datetime=$(date +"%Y%m%d_%H-%M-%S")

# 2. Создаем путь к новой директории бэкапа
target_dir="./save/$current_datetime"
mkdir -p "$target_dir"
echo "Создана директория: $target_dir"

# 3. Перебираем только объекты первого уровня в текущей папке
for item in ./*; do
    # Убираем префикс "./" для удобства проверки
    item_name="${item#./}"

    # Пропускаем папку 'save'
    if [ "$item_name" == "save" ]; then
        continue
    fi

    # Копируем ТОЛЬКО файлы (пропуская любые поддиректории)
    if [ -f "$item" ]; then
        cp "$item" "$target_dir/"
        echo "Скопирован файл: $item_name"
    fi
done

echo "Копирование завершено!"
