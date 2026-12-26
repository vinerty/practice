-- Общая схема. При первом запуске сервер добавляет демонстрационные данные.
CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY,
    login TEXT UNIQUE NOT NULL,
    name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('manager','worker')),
    salt TEXT NOT NULL,
    password_hash TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS tasks (
    id INTEGER /*identity*/ PRIMARY KEY,
    title TEXT NOT NULL CHECK (length(trim(title)) BETWEEN 1 AND 120),
    description TEXT NOT NULL DEFAULT '' CHECK (length(description) <= 2000),
    worker INTEGER NOT NULL REFERENCES users(id),
    status TEXT NOT NULL CHECK (status IN ('new','active','done'))
);
CREATE INDEX IF NOT EXISTS tasks_worker ON tasks(worker);

-- Пароли проверяются через PBKDF2-SHA256 с индивидуальной солью.
INSERT INTO users VALUES
(1,'manager','Олег Миронов','manager','67ce8460221f5666946a128e793a22c9','5561839898100e1bceee5eb829c6bc668797a428855ef603784d4a5f8371f0c0'),
(2,'anna','Анна Орлова','worker','f6a4c24f49404f8bd9a03217c6219731','65efe33dc74b6c3fcfc9ccae07acb8ee2089407e7ae001ce3e03d6ca1af6246d'),
(3,'ivan','Иван Белов','worker','d00d9c4249d3333105044b41f5db5669','544ab6e5928c268720d24a285122dac2422fc428eba8f1ae3287ddadd9ee8f41')
ON CONFLICT DO NOTHING;

-- Отдельная отметка нужна, чтобы удалённые задачи не появлялись после перезапуска.
CREATE TABLE IF NOT EXISTS migrations (version INTEGER PRIMARY KEY);
INSERT INTO tasks(title, description, worker, status)
SELECT * FROM (
    SELECT 'Собрать материалы для каталога' AS title, 'Проверить фотографии и цены в прайс-листе.' AS description, 2 AS worker, 'done' AS status
    UNION ALL SELECT 'Настроить форму заявки','Проверить отправку письма на почту отдела продаж.',3,'active'
    UNION ALL SELECT 'Подготовить макет обложки','Согласовать два варианта с заказчиком.',2,'active'
    UNION ALL SELECT 'Обновить контакты на сайте','Добавить адрес нового офиса и часы работы.',3,'new'
    UNION ALL SELECT 'Сверстать коммерческое предложение','Использовать утверждённый шаблон агентства.',2,'new'
) AS examples WHERE NOT EXISTS (SELECT 1 FROM migrations WHERE version=1);
INSERT INTO migrations VALUES (1) ON CONFLICT DO NOTHING;

-- Случайный ключ связывает браузер с пользователем на 8 часов.
CREATE TABLE IF NOT EXISTS sessions (
    token TEXT PRIMARY KEY,
    uid INTEGER NOT NULL REFERENCES users(id),
    expires BIGINT NOT NULL
);
