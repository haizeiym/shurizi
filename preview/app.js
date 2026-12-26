const QUOTES = [
  { school: "dao", schoolName: "道家", text: "上善若水。水善利万物而不争。", cite: "老子 · 道德经" },
  { school: "dao", schoolName: "道家", text: "知人者智，自知者明。胜人者有力，自胜者强。", cite: "老子 · 道德经" },
  { school: "dao", schoolName: "道家", text: "天地有大美而不言。", cite: "庄子 · 知北游" },
  { school: "fo", schoolName: "佛家", text: "过去心不可得，现在心不可得，未来心不可得。", cite: "金刚经" },
  { school: "fo", schoolName: "佛家", text: "應無所住，而生其心。", cite: "金刚经" },
  { school: "fo", schoolName: "佛家", text: "诸恶莫作，众善奉行。", cite: "法句经" },
  { school: "ru", schoolName: "儒家", text: "学而时习之，不亦说乎。", cite: "论语 · 学而" },
  { school: "ru", schoolName: "儒家", text: "己所不欲，勿施于人。", cite: "论语 · 颜渊" },
  { school: "ru", schoolName: "儒家", text: "博学之，审问之，慎思之，明辨之，笃行之。", cite: "中庸" },
];

const SURPRISE_PAGES = [
  {
    title: "今日",
    body: "2026年12月26日，星期六。距下一节日元旦还有 6 天，节日连休三天。当日摩羯座，再过 25 天进入水瓶座。",
  },
  {
    title: "岁时",
    body: "黄帝 4723 年，丙午马年，庚子月，甲戌日。农历冬月十八。节气冬至，再过 10 天到小寒。彭祖百忌：甲不开仓，戌不吃犬。今日调休。",
  },
  {
    title: "心上事",
    body: "有待办时列出未完成事项；没有待办时，换成道家、佛家、儒家语录。",
  },
];

const STORE_TODOS = "shurizi.todos.preview";

const state = {
  scene: "todo",
  surpriseIndex: 0,
  todos: loadTodos(),
  quote: QUOTES[5],
};

const els = {
  todoPanel: document.getElementById("todoPanel"),
  quotePanel: document.getElementById("quotePanel"),
  todoList: document.getElementById("todoList"),
  quoteText: document.getElementById("quoteText"),
  quoteSource: document.getElementById("quoteSource"),
  quoteSchool: document.getElementById("quoteSchool"),
  surpriseSheet: document.getElementById("surpriseSheet"),
  surpriseCard: document.getElementById("surpriseCard"),
  todoDialog: document.getElementById("todoDialog"),
  todoInput: document.getElementById("todoInput"),
};

function loadTodos() {
  try {
    const raw = localStorage.getItem(STORE_TODOS);
    if (raw) return JSON.parse(raw);
  } catch (err) {
    console.error("读取待办失败", err);
  }
  return [
    { id: "1", text: "整理年终清单", done: false },
    { id: "2", text: "给家人打电话", done: false },
    { id: "3", text: "确认元旦出行", done: false },
  ];
}

function saveTodos() {
  try {
    localStorage.setItem(STORE_TODOS, JSON.stringify(state.todos));
  } catch (err) {
    console.error("保存待办失败", err);
  }
}

function renderTodos() {
  els.todoList.innerHTML = state.todos
    .map(
      (todo) => `
      <li>
        <label>
          <input type="checkbox" data-id="${todo.id}" ${todo.done ? "checked" : ""} />
          <span class="${todo.done ? "done" : ""}">${todo.text}</span>
        </label>
      </li>`
    )
    .join("");
}

function renderQuote() {
  const pick = QUOTES[Math.floor(Date.now() / 86400000) % QUOTES.length];
  state.quote = pick;
  els.quoteText.textContent = pick.text;
  els.quoteSource.textContent = pick.cite;
  els.quoteSchool.textContent = pick.schoolName;
}

function setScene(scene) {
  state.scene = scene;
  const hasTodo = scene === "todo";
  els.todoPanel.classList.toggle("hidden", !hasTodo);
  els.quotePanel.classList.toggle("hidden", hasTodo);
  document.querySelectorAll("[data-scene]").forEach((btn) => {
    btn.classList.toggle("is-on", btn.dataset.scene === scene);
  });
  if (!hasTodo) renderQuote();
}

function openDialog() {
  els.todoDialog.classList.remove("hidden");
  els.todoInput.value = "";
  els.todoInput.focus();
}

function closeDialog() {
  els.todoDialog.classList.add("hidden");
}

function renderSurprise() {
  const page = SURPRISE_PAGES[state.surpriseIndex];
  els.surpriseCard.innerHTML = `<h3>${page.title}</h3><p>${page.body}</p>`;
}

document.querySelectorAll("[data-scene]").forEach((btn) => {
  btn.addEventListener("click", () => setScene(btn.dataset.scene));
});

document.getElementById("addTodoBtn").addEventListener("click", openDialog);
document.getElementById("addTodoBtnEmpty").addEventListener("click", openDialog);
document.getElementById("cancelTodo").addEventListener("click", closeDialog);

document.getElementById("todoForm").addEventListener("submit", (event) => {
  event.preventDefault();
  const text = els.todoInput.value.trim();
  if (!text) return;
  state.todos.unshift({ id: String(Date.now()), text, done: false });
  saveTodos();
  renderTodos();
  setScene("todo");
  closeDialog();
});

els.todoList.addEventListener("change", (event) => {
  const id = event.target.dataset.id;
  const todo = state.todos.find((item) => item.id === id);
  if (!todo) return;
  todo.done = event.target.checked;
  saveTodos();
  renderTodos();
});

document.getElementById("surpriseBtn").addEventListener("click", () => {
  renderSurprise();
  els.surpriseSheet.classList.remove("hidden");
  document.querySelector(".dock").classList.add("hidden");
  state.surpriseIndex = (state.surpriseIndex + 1) % SURPRISE_PAGES.length;
});

document.getElementById("closeSheet").addEventListener("click", () => {
  els.surpriseSheet.classList.add("hidden");
  document.querySelector(".dock").classList.remove("hidden");
});

renderTodos();
setScene("todo");
