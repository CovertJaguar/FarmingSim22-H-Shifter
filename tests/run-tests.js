// Runs the Lua test suite on the mod in this repository.
const path = require('path');
const { lua, lauxlib, lualib, to_luastring } = require('fengari');

const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);

const file = path.join(__dirname, 'hshifter-test.lua');
const status = lauxlib.luaL_dofile(L, to_luastring(file));
if (status !== lua.LUA_OK) {
    console.error('Lua error: ' + lua.lua_tojsstring(L, -1));
    process.exit(1);
}
