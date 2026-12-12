# QuakeGodot

https://uri1709.github.io/QuakeGodot/

Мини-шутер на **Godot 4.7.2** (GDScript, Forward Plus на десктопе, Compatibility в вебе).

Цель: убить 10 врагов, затем появится босс.

## Управление

| Клавиша | Действие |
|---|---|
| `W A S D` | движение |
| `Space` | прыжок (с распрыжкой) |
| `ЛКМ` | выстрел |
| `1` / `2` | рейлган / ракетница |
| `Esc` | пауза (Продолжить / Заново / Выход) |
| `F5` | перезапуск уровня |
| `F11` | полный экран |

## Запуск локально

Откройте `project.godot` в Godot 4.7.2 и нажмите **F5**.

## Публикация в браузере (GitHub Pages)

В проект добавлен пресет **Web** (`export_presets.cfg`) и CI-workflow
`.github/workflows/deploy-web.yml`, который собирает веб-версию и публикует её на
GitHub Pages при push в `main`/`master`.

### Шаги

1. **Создайте репозиторий** и закоммитьте проект (GitHub Desktop сделает это сам).
   Движок (`Godot_v*.exe`, `*.zip`) в репозиторий не попадает — он в `.gitignore`.
2. **Включите Pages**: на GitHub → `Settings` → `Pages` → **Source: GitHub Actions**.
3. **Сделайте push** в `main`. Workflow соберёт игру и опубликует её.
4. Через 1–2 минуты игра будет доступна по адресу
   `https://<ваш-логин>.github.io/<имя-репозитория>/`.

### Как это работает

- CI использует образ `barichello/godot-ci:4.7.2` с уже установленными
  export-шаблонами, поэтому локально ничего скачивать не нужно.
- Пресет Web собран с `variant/thread_support=false`, чтобы игра работала на
  GitHub Pages (он не отдаёт COOP/COEP заголовки, нужные для многопоточного
  `SharedArrayBuffer`).
- В [`project.godot`](project.godot) задан `rendering/renderer/rendering_method.web="gl_compatibility"`
  — обязательный рендерер для Web; на десктопе остаётся Forward Plus.

### Ручной экспорт (без CI)

1. Скачайте **Export Templates 4.7.2** со страницы загрузки Godot и установите
   их (Editor → Manage Export Templates).
2. Editor → `Project` → `Export` → `Web` → **Export Project** в папку `docs/`.
3. Закоммитьте папку `docs/` и включите Pages → Source: **Deploy from a branch** →
   ветка `main`, папка `/docs`.

> Папка `docs/` исключена из `.gitignore` по умолчанию (её создаёт CI).
> При ручном экспорте уберите `docs/` из `.gitignore`.
