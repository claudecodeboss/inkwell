const u = "https://claudecodeboss.github.io/inkwell/inkwell-widget.js"
const fm = FileManager.local(), p = fm.joinPath(fm.documentsDirectory(), "inkwell-code.js")
let code = ""
try { code = await new Request(u + "?t=" + Date.now()).loadString(); fm.writeString(p, code) } catch (e) { if (fm.fileExists(p)) code = fm.readString(p) }
const AF = Object.getPrototypeOf(async function () {}).constructor
await new AF(code)()
