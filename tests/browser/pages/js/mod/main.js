import { n, add } from "./dep.js";
import * as all from "./dep.js";
import dflt from "./dep.js";
L("main", n, dflt, document.currentScript, typeof this);
add();
L(n, all.n, import.meta.url);
