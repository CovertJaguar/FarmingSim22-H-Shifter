const fs = require('fs');
const { lua, lauxlib, lualib, to_luastring } = require('fengari');

const file = process.argv[2];
const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);

const status = lauxlib.luaL_loadfile(L, to_luastring(file));
if (status !== lua.LUA_OK) {
    console.error('Lua syntax error:\n' + lua.lua_tojsstring(L, -1));
    process.exit(1);
}
console.log('Lua syntax OK: ' + file);
