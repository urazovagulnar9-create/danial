// Открывает страницу в jsdom, нажимает «Сгенерировать» и смотрит,
// появился ли пароль в id="password".
//
//     node check-generate.js parol.html
//
// Печатает одну строку - причину. Код завершения 0, если пароль появился.

const fs = require('fs');

let jsdom;
try {
  jsdom = require('jsdom');
} catch {
  console.log('jsdom не установлен - запусти npm install в папке проекта');
  process.exit(1);
}
const { JSDOM, VirtualConsole } = jsdom;

const page = process.argv[2];
const html = fs.readFileSync(page, 'utf8');

// runScripts: 'dangerously' - запустить JavaScript страницы, как в браузере.
// Ошибки в скриптах страницы ловим сами, чтобы назвать их в причине.
const errors = [];
const virtualConsole = new VirtualConsole();
virtualConsole.on('jsdomError', (e) => errors.push(e.message));

const dom = new JSDOM(html, { runScripts: 'dangerously', virtualConsole });
const document = dom.window.document;

const button = document.getElementById('generate');
const password = document.getElementById('password');

if (!button || !password) {
  console.log('нет кнопки id="generate" или элемента id="password"');
  process.exit(1);
}

button.click();
const text = password.textContent.trim();

if (text !== '') {
  console.log(`после нажатия в id="password" появился пароль из ${text.length} символов`);
  process.exit(0);
}

const why = errors.length ? ` (ошибка в скрипте: ${errors[0]})` : '';
console.log(`после нажатия id="password" пустой${why}`);
process.exit(1);
