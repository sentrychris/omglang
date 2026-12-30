# 12. Classes

A dict holds values that belong together, and procs do something with them. When some procs
only make sense for one kind of dict, a class puts both in one place.

## A class and its objects

This one is for what lies in a shopping cart. Prices are in cents, so that they are whole
numbers:

```omg
;;;omg
class Item {
    proc init(name, price, count := 1) {
        self.name := name
        self.price := price
        self.count := count
    }

    proc cost() { return self.price * self.count }
}

alloc tea := Item("tea", 320, 2)
alloc bread := Item("bread", 410)

emit tea.cost()                 # 640
emit bread.cost()               # 410
emit bread.name                 # bread

tea.count += 1
emit tea.cost()                 # 960
```

- `Item(...)` makes an **object**: one item with values of its own. It calls `init`, which gets what
  stands in the parentheses.
- `self` is the object at hand. It is always there, and you do not list it among the
  parameters.
- `self.name := name` gives the object a **field**. You read it with a dot, `bread.name`, and can
  change it.
- A proc of a class is called a **method**: `tea.cost()` runs `cost` with `tea` as `self`.

A name that an object does not have is an error, and it says so:

<!-- file: slip.omg -->
<!-- omg: wrong -->
```omg
;;;omg
class Item {
    proc init(name) { self.name := name }
}
emit Item("tea").nmae
```

```console
$ omg slip.omg
Traceback (most recent call last):
  File "...slip.omg", line 5, column 18, in <top-level>
    emit Item("tea").nmae
                     ^^^^
KeyError: Item has no field or method 'nmae' (did you mean 'name'?)
```

## Values to begin with

`alloc` in a class gives every new object a field. Each gets a value of its own, so two carts do not
share one list:

```omg
;;;omg
import "std/list" as list

class Cart {
    alloc items := []
    alloc discount := 0

    proc add(name, price) {
        append(self.items, {name: name, price: price})
        return self
    }

    proc total() {
        alloc sum := list.sum([item.price for item in self.items])
        return round(sum * (1 - self.discount))
    }
}

alloc mine := Cart()
mine.add("tea", 320).add("bread", 410)
mine.discount := 0.1
emit mine.total()               # 657
emit length(Cart().items)       # 0
```

A class without `init` needs nothing in the parentheses. `add` gives the cart back, so that the
next call can stand right behind it.

## One more kind

Apples are sold by weight. They are an item like the others, only their cost is worked out in
another way. `extends` takes over everything from a class, and you write what is different:

<!-- file: shop.omg -->
```omg
;;;omg
import "std/list" as list

class Item {
    proc init(name, price, count := 1) {
        self.name := name
        self.price := price
        self.count := count
    }

    proc cost() { return self.price * self.count }

    proc line() { return f"{self.name:<10}{self.cost() / 100:>8.2}" }
}

# Something with a price for a kilogram.
class Weighed extends Item {
    proc init(name, price, grams) {
        super.init(name, price)
        self.grams := grams
    }

    proc cost() { return round(self.price * self.grams / 1000) }

    proc line() { return f"{super.line()}  ({self.grams} g)" }
}

alloc items := [Item("tea", 320, 2), Weighed("apples", 250, 1300)]
for item in items { emit item.line() }

emit list.sum([item.cost() for item in items])      # 965
emit items[1] is Item                               # true
emit items[0] is Weighed                            # false
```

```output
tea           6.40
apples        3.25  (1300 g)
965
true
false
```

- `super.line()` calls the method that the class would have without its own one.
- The loop does not ask what kind an item is. `item.line()` finds the right method, and `line` of
  `Item` calls the `cost` of `Weighed` for the apples. A third kind can come later, and the loop
  stays as it is. That is what classes are good for.
- `is` asks whether something is an object of this class, or of one that extends it.

## Two names for one object

An object is like a list: another name for it is no copy. `{**item}` makes one:

```omg
;;;omg
class Item {
    proc init(name, count) {
        self.name := name
        self.count := count
    }
}

alloc tea := Item("tea", 2)
alloc same := tea
alloc copy := {**tea}
same.count := 5

emit tea.count                  # 5
emit copy.count                 # 2
emit copy is Item               # true
emit copy == Item("tea", 2)     # true
```

Two objects are equal when they have the same class and all fields are equal.

## Objects with `+`, `<` and a text of their own

An amount of money is a number of cents, but people want to read `6.40 EUR`. With methods whose names have `__` at both
ends a class says how its objects are shown, and what the signs of the language mean for them:

```omg
;;;omg
import "std/list" as list

class Money {
    proc init(cents) { self.cents := cents }

    proc __str__() { return f"{self.cents / 100:.2} EUR" }
    proc __add__(other) { return Money(self.cents + other.cents) }
    proc __cmp__(other) { return self.cents - other.cents }
}

alloc tea := Money(640)
alloc apples := Money(325)

emit tea + apples               # 9.65 EUR
emit f"The tea is {tea}."       # The tea is 6.40 EUR.
emit tea < apples               # false
emit [tea, apples]              # [6.40 EUR, 3.25 EUR]
emit list.sort([tea, apples])   # [3.25 EUR, 6.40 EUR]
```

- `__str__` gives the text wherever one is needed: for `emit`, in f-strings, in a list that is shown.
- `__add__` is `+`. What it gives is up to you, and here it is a new `Money`.
- `__cmp__` compares: below 0 if the object comes before the other one, 0 if they are equal, above 0 if it
  comes after. That is enough for `<`, `<=`, `>`, `>=`, `==`, and with them for sorting.

There are [more of them](../03-language-tour.md#operators-for-your-own-classes), for `-`, `x[0]`, `in` or `length(x)`. Take them where every
reader knows what the sign means. `cart + "tea"` is a riddle, `cart.add("tea")` is not.

## Saying what a field holds

A field can have a type, as a [parameter](05-procs-and-modules.md) can. Then nothing else gets
into it, wherever in the program somebody tries:

<!-- file: account.omg -->
<!-- omg: wrong -->
```omg
;;;omg
class Account {
    alloc owner: String
    alloc cents: Int := 0

    proc init(owner) { self.owner := owner }
}

alloc mine := Account("Ada")
mine.cents += 500
emit mine.cents
mine.cents := "all of it"
```

```console
$ omg account.omg
500
Traceback (most recent call last):
  File "...account.omg", line 12, column 6, in <top-level>
    mine.cents := "all of it"
         ^^^^^
TypeError: Account.cents must be Int, not String
```

`alloc owner: String` has no value to begin with, so `init` has to give it one. `omg --check account.omg` finds the
line without running anything. Types are never needed. They are worth it for what lives long and is changed from many
places, because a wrong value is found where it is put in, and not where it is missed later.

## For the class itself

What belongs to no single object has `static` in front, and is called with the name of the class.
Most often that is another way to make an object:

```omg
;;;omg
import "std/str" as str

class Item {
    proc init(name, price) {
        self.name := name
        self.price := price
    }

    # An item from a line such as "bread 4.10".
    static proc read(line) {
        alloc words := str.words(line)
        return Item(list_join(words[:-1], " "), round(float(words[-1]) * 100))
    }
}

alloc item := Item.read("rye bread 4.10")
emit item.name                  # rye bread
emit item.price                 # 410
```

## Do you need one?

Many programs do well without. A dict is enough for values that are only kept and shown, such as the
tasks on [page 7](07-command-line-tool.md), and a [module](05-procs-and-modules.md) is enough for procs
that keep nothing. Make a class when an object changes over time and only its methods should do that,
as in a cart, or when there are several kinds of a thing that can do the same.

## Try it yourself

Write a class `Gift` that extends `Item` of `shop.omg`. It costs 150 more for the wrapping, however many
there are, and its line ends with "  (as a gift)".

<details>
<summary>An answer</summary>

<!-- omg: part -->
```omg
class Gift extends Item {
    proc cost() { return super.cost() + 150 }

    proc line() { return super.line() + "  (as a gift)" }
}
```

It has no `init` of its own, so it takes the one of `Item`: `Gift("tea", 320, 2)`.

</details>

Next: [a project](13-project.md)
