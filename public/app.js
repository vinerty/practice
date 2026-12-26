const $ = selector => document.querySelector(selector)
const form = $('#editor')
const statusNames = {new:'Новая', active:'В работе', done:'Выполнена'}
let tasks, workers, manager

// Один способ отправки для всех форм. После успеха перечитываем данные.
async function post(url, source) {
  const body = source ? new URLSearchParams(new FormData(source)) : null
  const response = await fetch(url, {method:'POST', body})
  if (response.ok || (response.status === 401 && url !== '/login')) location.reload()
  else alert(await response.text())
}

$('#login').onsubmit = event => {
  event.preventDefault()
  post('/login', $('#login'))
}
form.onsubmit = event => {
  event.preventDefault()
  post('/save', form)
}

async function start() {
  const response = await fetch('/tasks')
  if (response.status === 401) return // Гость видит только вход.
  if (!response.ok) return alert('Ошибка загрузки')
  const data = await response.json()
  tasks = data.tasks
  workers = data.workers
  manager = data.user.role === 'manager'
  $('#login').hidden = true
  $('main').hidden = false
  $('#profile').textContent = data.user.name + (manager ? ' · Менеджер' : ' · Исполнитель')
  $('#create').hidden = $('#worker').hidden = !manager

  // Одни и те же варианты нужны в фильтрах и в редакторе.
  for (const w of workers) {
    $('#worker').add(new Option(w.name, w.id))
    form.elements.worker.add(new Option(w.name, w.id))
  }
  for (const key in statusNames) {
    $('#status').add(new Option(statusNames[key], key))
    form.elements.status.add(new Option(statusNames[key], key))
  }
  show()
}

function resetFilters() {
  $('#status').value = $('#worker').value = ''
  show()
}

function show() {
  const status = $('#status').value
  const worker = Number($('#worker').value)
  const list = $('ul')
  list.replaceChildren()
  for (const task of tasks) {
    // Пустой фильтр пропускает все задачи.
    if (status && task.status !== status) continue
    if (worker && task.worker !== worker) continue

    const row = document.createElement('li')
    row.innerHTML = '<button><span></span><small></small><small></small></button>'
    const button = row.firstChild
    // Данные вставляем как текст, чтобы браузер не выполнял HTML из названий.
    button.children[0].textContent = task.title
    button.children[1].textContent = workers.find(w => w.id === task.worker)?.name
    button.children[2].textContent = statusNames[task.status]
    button.onclick = () => edit(task)
    list.append(row)
  }
  $('#count').textContent = '(' + list.children.length + ')'
  if (!list.children.length) list.textContent = 'Задач нет'
}

function edit(task = {}) {
  form.reset()
  $('h2').textContent = task.id ? 'Задача' : 'Новая задача'
  // Имена полей совпадают с названиями столбцов в базе.
  for (const field of form.querySelectorAll('[name]')) {
    if (field.name in task) field.value = task[field.name]
    field.disabled = !manager
  }
  form.elements.id.value = task.id || ''
  $('#remove').hidden = !manager || !task.id
  $('#save').hidden = !manager
  $('dialog').showModal()
}

function removeTask() {
  if (confirm('Удалить задачу?')) post('/delete', form)
}

start().catch(() => alert('Нет связи с сервером'))
