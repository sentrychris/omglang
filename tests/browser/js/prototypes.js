// Prototypes that cannot be: of themselves, of what is fixed.
function t(name, f) { var r; try { r = f(); r = typeof r == "object" || typeof r == "function" ? typeof r : String(r); } catch (e) { r = e.name + ": " + e.message; } console.log(name + ": " + r); }
var a = {}, b = Object.create(a), c = Object.create(b);
t("a c", function () { return Object.setPrototypeOf(a, c); });
t("a a", function () { return Object.setPrototypeOf(a, a); });
t("a.__proto__", function () { a.__proto__ = b; return a.__proto__ === Object.prototype; });
t("Reflect", function () { return Reflect.setPrototypeOf(a, c); });
t("same", function () { return Reflect.setPrototypeOf(b, a); });
t("sealed", function () { var x = Object.preventExtensions({}); return Object.setPrototypeOf(x, a); });
t("sealed same", function () { var x = Object.preventExtensions({}); return Object.setPrototypeOf(x, Object.prototype) === x; });
t("sealed Reflect", function () { var x = Object.preventExtensions({}); return Reflect.setPrototypeOf(x, a); });
t("sealed __proto__", function () { "use strict"; var x = Object.freeze([]); x.__proto__ = a; return x.__proto__ === Array.prototype; });
t("Object.prototype", function () { return Object.setPrototypeOf(Object.prototype, a); });
t("Object.prototype null", function () { return Object.setPrototypeOf(Object.prototype, null) === Object.prototype; });
t("Object.prototype Reflect", function () { return Reflect.setPrototypeOf(Object.prototype, {}); });
t("Object.prototype __proto__", function () { Object.prototype.__proto__ = {}; return 1; });
t("through a proxy", function () { var x = {}, p = new Proxy(x, {}); Object.setPrototypeOf(x, p); return "allowed"; });
t("function", function () { function F() {} var g = Object.create(F); return Object.setPrototypeOf(F, g); });
t("Reflect.setPrototypeOf no object", function () { return Reflect.setPrototypeOf(1, a); });
t("Reflect.setPrototypeOf bad", function () { return Reflect.setPrototypeOf({}, 1); });
t("primitive", function () { return Object.setPrototypeOf(1, a); });
t("undefined", function () { return Object.setPrototypeOf(undefined, a); });
t("no proto", function () { return Object.setPrototypeOf({}); });
t("proto to 1", function () { var o = {}; o.__proto__ = 1; return o.__proto__ === Object.prototype; });
t("proxy sealed", function () { var x = Object.preventExtensions({}); return Reflect.setPrototypeOf(new Proxy(x, {}), a); });
t("proxy sealed throws", function () { var x = Object.preventExtensions({}); return Object.setPrototypeOf(new Proxy(x, {}), a); });
t("literal", function () { var o = {__proto__: a}; return Object.getPrototypeOf(o) === a; });
class S extends Array {} t("instanceof through a proxy", function () { return new Proxy({}, {getPrototypeOf: function () { return Array.prototype; }}) instanceof Array; });
