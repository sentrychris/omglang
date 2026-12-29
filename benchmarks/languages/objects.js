"use strict";
const bench = require("./bench.js");

class Shape {
    scale = 1;
    constructor(w) {
        this.w = w;
    }
    area() {
        return 0;
    }
    scaled() {
        return this.area() * this.scale;
    }
}

class Square extends Shape {
    area() {
        return this.w * this.w;
    }
}

class Strip extends Shape {
    scale = 2;
    area() {
        return this.w * 3;
    }
}

function run(n) {
    const shapes = [];
    for (let i = 0; i < 100; i++) shapes.push(i % 2 === 0 ? new Square(i) : new Strip(i));
    let total = 0;
    for (let i = 0; i < n; i++) total += shapes[i % 100].scaled();
    return total;
}

bench.finish(run(bench.size(1500000)));
