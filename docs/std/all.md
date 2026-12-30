<!-- Made from tools/doc/std.toml and the comments of the modules by tools/doc/omg-doc.omg. -->

# The library on one page

All that the [standard library](README.md) has, to search with Ctrl+F. Each name leads to
its description, with examples.

## std/str

Working with text. [More](str.md)

- [`str.is_space(c: String): Bool`](str.md#is_space): Is there something in `c`, and nothing but blanks, tabs and ends of lines?
- [`str.is_digit(c: String): Bool`](str.md#is_digit): Is there something in `c`, and nothing but the digits 0 to 9?
- [`str.is_alpha(c: String): Bool`](str.md#is_alpha): Is there something in `c`, and nothing but the letters A to Z and a to z?
- [`str.is_alnum(c: String): Bool`](str.md#is_alnum): Is there something in `c`, and nothing but the letters A to Z and a to z, and digits?
- [`str.is_hex_digit(c: String): Bool`](str.md#is_hex_digit): Is there something in `c`, and nothing but digits of hexadecimal numbers?
- [`str.trim_left(s: String): String`](str.md#trim_left): `s` without the blanks, tabs and ends of lines at its beginning.
- [`str.trim_right(s: String): String`](str.md#trim_right): `s` without those at its end.
- [`str.trim(s: String): String`](str.md#trim): `s` without those at both ends.
- [`str.split(s: String, sep: String, most: Int := -1): [String]`](str.md#split): The parts of `s` between every `sep`.
- [`str.words(s: String): [String]`](str.md#words): The words of `s`: what stands between blanks, tabs and ends of lines.
- [`str.split_lines(s: String): [String]`](str.md#split_lines): The lines of a text, without what ends them (`\n`, `\r\n` or `\r`).
- [`str.join(parts: List, sep: String): String`](str.md#join): The items of a list as one text, with `sep` between them.
- [`str.starts_with(s: String, prefix: String): Bool`](str.md#starts_with): Does `s` begin with `prefix`?
- [`str.ends_with(s: String, suffix: String): Bool`](str.md#ends_with): Does `s` end with `suffix`?
- [`str.trim_prefix(s: String, prefix: String): String`](str.md#trim_prefix): `s` without `prefix` at its beginning, if it is there.
- [`str.trim_suffix(s: String, suffix: String): String`](str.md#trim_suffix): `s` without `suffix` at its end, if it is there.
- [`str.to_int(s: String, otherwise := none)`](str.md#to_int): The whole number that is written in `s`, or `otherwise` if there is none.
- [`str.to_float(s: String, otherwise := none)`](str.md#to_float): The number that is written in `s`, as a Float, or `otherwise` if there is none.
- [`str.contains(s: String, sub: String): Bool`](str.md#contains): Is `sub` somewhere in `s`?
- [`str.count(s: String, sub: String): Int`](str.md#count): How often `sub` is in `s`, not counting those that overlap.
- [`str.replace(s: String, old: String, new_s: String, max_count: Int := -1): String`](str.md#replace): `s` with `new_s` wherever `old` was.
- [`str.replace_all(s: String, old: String, new_s: String): String`](str.md#replace_all): The same as `replace` without `max_count`.
- [`str.to_upper(s: String): String`](str.md#to_upper): `s` with the letters a to z as A to Z, and everything else as it is.
- [`str.to_lower(s: String): String`](str.md#to_lower): `s` with the letters A to Z as a to z, and everything else as it is.
- [`str.capitalize(s: String): String`](str.md#capitalize): `s` with its first letter as a capital one and all others as small ones, for A to Z only.
- [`str.upper(s: String): String`](str.md#upper): `s` in capital letters, whatever alphabet it is written in.
- [`str.lower(s: String): String`](str.md#lower): `s` in small letters, whatever alphabet it is written in.
- [`str.repeat(s: String, n: Int): String`](str.md#repeat): `s`, `n` times.
- [`str.pad_left(s: String, width: Int, ch: String := " "): String`](str.md#pad_left): `s` with `ch` in front of it until it has `width` characters.
- [`str.pad_right(s: String, width: Int, ch: String := " "): String`](str.md#pad_right): `s` with `ch` behind it until it has `width` characters.
- [`str.center(s: String, width: Int, ch: String := " "): String`](str.md#center): `s` in the middle of `width` characters.
- [`str.wrap(s: String, width: Int): String`](str.md#wrap): `s` in lines of at most `width` characters, broken between words.
- [`str.chars(s: String): [String]`](str.md#chars): The characters of a text as a list.
- [`str.quoted(s: String): String`](str.md#quoted): `s` as it is written in a program: in quotes, with `\n` for the end of a line.
- [`str.reverse(s: String): String`](str.md#reverse): `s` from its end to its beginning.
- [`str.index_of(s: String, sub: String): Int`](str.md#index_of): Where `sub` begins in `s`, or -1.
- [`str.last_index_of(s: String, sub: String): Int`](str.md#last_index_of): Where the last `sub` in `s` begins, or -1.

## std/list

Searching, sorting and rebuilding lists. [More](list.md)

- [`list.map(xs: List, fn: Proc | Dict): List`](list.md#map): What `fn` makes of each item.
- [`list.filter(xs: List, fn: Proc | Dict): List`](list.md#filter): The items that `fn` says true to.
- [`list.reduce(xs: List, init, fn: Proc | Dict)`](list.md#reduce): One value out of many: `fn` gets what there is so far, `init` at first, and the next item, and returns what there is then.
- [`list.any(xs: List, fn: Proc | Dict): Bool`](list.md#any): Does `fn` say true to at least one item?
- [`list.all(xs: List, fn: Proc | Dict): Bool`](list.md#all): Does `fn` say true to every item?
- [`list.find(xs: List, fn: Proc | Dict)`](list.md#find): The first item that `fn` says true to, or `none`.
- [`list.find_index(xs: List, fn: Proc | Dict): Int`](list.md#find_index): Where the first item is that `fn` says true to, or -1.
- [`list.contains(xs: List, val): Bool`](list.md#contains): Is there an item equal to `val`?
- [`list.index_of(xs: List, val): Int`](list.md#index_of): Where the first item equal to `val` is, or -1.
- [`list.count(xs: List, val): Int`](list.md#count): How many items are equal to `val`.
- [`list.tally(xs: List): {Int}`](list.md#tally): How often each item is there, as a dict.
- [`list.partition(xs: List, fn: Proc | Dict): [List]`](list.md#partition): Two lists: the items that `fn` says true to, and the others.
- [`list.copy(xs: List): List`](list.md#copy): A list of its own with the same items, as `xs[:]`.
- [`list.reverse(xs: List): List`](list.md#reverse): The items from the last to the first.
- [`list.concat(a: List, b: List): List`](list.md#concat): The items of both, as `a + b`.
- [`list.flatten(xs: List): List`](list.md#flatten): Lists in the list are replaced by their items, one level deep.
- [`list.chunk(xs: List, size: Int): [List]`](list.md#chunk): Pieces of `size` items each; the last one may have fewer.
- [`list.zip(a: List, b: List): [List]`](list.md#zip): Pairs of the items at the same place in two lists, as far as the shorter one goes.
- [`list.enumerate(xs: List): [List]`](list.md#enumerate): Pairs of a place and the item there.
- [`list.take(xs: List, n: Int): List`](list.md#take): The first `n` items, or all if there are fewer.
- [`list.drop(xs: List, n: Int): List`](list.md#drop): All but the first `n` items.
- [`list.get(xs: List, i: Int, otherwise := none)`](list.md#get): The item at `i`, or `otherwise` if the list is not that long.
- [`list.insert(xs: List, i: Int, item)`](list.md#insert): Put `item` into the list itself, so that it is at `i` and what was there comes after it.
- [`list.remove(xs: List, item): Bool`](list.md#remove): Take the first item that is equal to `item` out of the list itself, and say whether there was one.
- [`list.unique(xs: List): List`](list.md#unique): Each item once, where it comes first.
- [`list.range(start: Int, stop: Int, step: Int := 1): [Int]`](list.md#range): The whole numbers from `start` up to `stop`, without that one, in steps.
- [`list.sum(xs: List)`](list.md#sum): All items added up, and 0 for an empty list.
- [`list.min(xs: List)`](list.md#min): The least item.
- [`list.max(xs: List)`](list.md#max): The greatest item.
- [`list.min_val(xs: List)`](list.md#min_val): The same as `min`.
- [`list.max_val(xs: List)`](list.md#max_val): The same as `max`.
- [`list.min_on(xs: List, key_fn: Proc | Dict)`](list.md#min_on): The item for which `key_fn` gives the least.
- [`list.max_on(xs: List, key_fn: Proc | Dict)`](list.md#max_on): The item for which `key_fn` gives the most.
- [`list.sort(xs: List, down: Bool := false): List`](list.md#sort): The items in order, the smallest first, or the greatest first if `down` is true.
- [`list.sort_on(xs: List, key_fn: Proc | Dict, down: Bool := false): List`](list.md#sort_on): The items in the order of what `key_fn` gives for each: numbers, texts, or lists of those, of which the second counts when the first are equal.
- [`list.sort_by(xs: List, cmp_fn: Proc | Dict): List`](list.md#sort_by): The items in the order that `cmp_fn(a, b)` says.
- [`list.binary_search(xs: List, target): Int`](list.md#binary_search): Where `target` is in a list that is sorted already, or -1.
- [`list.group_by(xs: List, key_fn: Proc | Dict): {List}`](list.md#group_by): The items in groups: a dict in which each list has the items for which `key_fn` gave the same.

## std/dict

Rebuilding dicts, and asking them for what may not be there. [More](dict.md)

- [`dict.keys(d: Dict): [String]`](dict.md#keys): The keys, as `dict_keys(d)`.
- [`dict.values(d: Dict): List`](dict.md#values): The values.
- [`dict.items(d: Dict): [List]`](dict.md#items): Pairs of a key and its value.
- [`dict.get(d: Dict, key, default_val := none)`](dict.md#get): The value of a key, or `default_val` if there is no such key.
- [`dict.copy(d: Dict): Dict`](dict.md#copy): A dict of its own with the same keys and values.
- [`dict.merge(a: Dict, b: Dict): Dict`](dict.md#merge): What is in `a` and in `b`.
- [`dict.options(given: Dict, usual: Dict, who: String): Dict`](dict.md#options): The settings of a call: those that are usual, with the given ones in their place.
- [`dict.is_empty(d: Dict): Bool`](dict.md#is_empty): Is nothing in it?
- [`dict.from_items(pairs: List): Dict`](dict.md#from_items): A dict out of pairs of a key and a value.
- [`dict.filter(d: Dict, fn: Proc | Dict): Dict`](dict.md#filter): Only the entries that `fn(key, value)` says true to.
- [`dict.map_values(d: Dict, fn: Proc | Dict): Dict`](dict.md#map_values): The same keys, with what `fn` makes of each value.
- [`dict.invert(d: Dict): {String}`](dict.md#invert): The values as keys and the keys as values.
- [`dict.pick(d: Dict, keys_list: List): Dict`](dict.md#pick): Only the entries with these keys.
- [`dict.omit(d: Dict, keys_list: List): Dict`](dict.md#omit): All entries but those with these keys.
- [`dict.sort(d: Dict, key_fn: Proc | Dict | None := none, down: Bool := false): Dict`](dict.md#sort): The same entries in the order of their keys, or, with a second argument, in the order of what `key_fn(key, value)` gives.

## std/set

Sets: things without an order that matters, each at most once. [More](set.md)

- [`set.make(): Dict`](set.md#make): An empty set.
- [`set.from_list(xs: List): Dict`](set.md#from_list): A set of all that is in a list.

## std/heap

Queues in which the most urgent comes first, and the largest few of many. [More](heap.md)

- [`heap.make_heap(cmp_fn: Proc | Dict): Dict`](heap.md#make_heap): An empty queue.
- [`heap.make_min_heap(): Dict`](heap.md#make_min_heap): A queue for numbers or texts in which the smallest comes first.
- [`heap.make_max_heap(): Dict`](heap.md#make_max_heap): A queue for numbers or texts in which the greatest comes first.
- [`heap.heap_sort(xs: List): List`](heap.md#heap_sort): The items of a list in order, as a new list.
- [`heap.nlargest(xs: List, k: Int, key_fn: Proc | Dict | None := none): List`](heap.md#nlargest): The `k` greatest of a list, the greatest first: numbers, texts, or lists of those, of which the second counts when the first are equal.
- [`heap.nsmallest(xs: List, k: Int, key_fn: Proc | Dict | None := none): List`](heap.md#nsmallest): The `k` smallest of a list, the smallest first, or those for which `key_fn` gives the least.

## std/math

More to calculate with. [More](math.md)

- [`math.PI`](math.md#pi): Half a turn in radians: how much longer a circle is than it is wide.
- [`math.TAU`](math.md#tau): A whole turn in radians: 2 * PI.
- [`math.E`](math.md#e): The base of natural logarithms.
- [`math.SQRT2`](math.md#sqrt2): The square root of 2.
- [`math.LN2`](math.md#ln2): The natural logarithm of 2.
- [`math.LN10`](math.md#ln10): The natural logarithm of 10.
- [`math.min(a, b)`](math.md#min): The smaller of two.
- [`math.max(a, b)`](math.md#max): The greater of two.
- [`math.clamp(x: Int | Float, lo: Int | Float, hi: Int | Float): Int | Float`](math.md#clamp): `x`, but not less than `lo` and not more than `hi`.
- [`math.sign(x: Int | Float): Int`](math.md#sign): -1 for a number below 0, 1 for one above, and 0 for 0.
- [`math.lerp(a: Int | Float, b: Int | Float, t: Int | Float): Int | Float`](math.md#lerp): The number that is as far between `a` and `b` as `t` says: `a` for 0, `b` for 1.
- [`math.approx_eq(a: Int | Float, b: Int | Float, eps: Int | Float := 0.000000001): Bool`](math.md#approx_eq): Are two numbers as good as equal, no further apart than `eps`?
- [`math.gcd(a: Int, b: Int): Int`](math.md#gcd): The greatest number that divides both.
- [`math.lcm(a: Int, b: Int): Int`](math.md#lcm): The smallest number that both divide.
- [`math.is_prime(n: Int): Bool`](math.md#is_prime): Is it a prime number?
- [`math.factorial(n: Int): Int`](math.md#factorial): `1 * 2 * ... * n`.
- [`math.deg_to_rad(d: Int | Float): Float`](math.md#deg_to_rad): Radians for degrees.
- [`math.rad_to_deg(r: Int | Float): Float`](math.md#rad_to_deg): Degrees for radians.
- [`math.hypot(x: Int | Float, y: Int | Float): Float`](math.md#hypot): How far the point (x, y) is from (0, 0): the long side of a triangle.
- [`math.exp(x: Int | Float): Float`](math.md#exp): `e` to the power of `x`.
- [`math.log2(x: Int | Float): Float`](math.md#log2): To what power 2 has to be raised to give `x`.
- [`math.log10(x: Int | Float): Float`](math.md#log10): To what power 10 has to be raised to give `x`.
- [`math.atan(x: Int | Float): Float`](math.md#atan): The angle whose tangent is `x`, from -PI/2 to PI/2.
- [`math.atan2(y: Int | Float, x: Int | Float): Float`](math.md#atan2): The angle of the point (x, y), from -PI to PI.
- [`math.asin(x: Int | Float): Float`](math.md#asin): The angle whose sine is `x`, from -PI/2 to PI/2.
- [`math.acos(x: Int | Float): Float`](math.md#acos): The angle whose cosine is `x`, from 0 to PI.
- [`math.mean(xs: List): Float`](math.md#mean): The average of a list of numbers.
- [`math.median(xs: List): Float`](math.md#median): The number in the middle when they are sorted, or the average of the two there.
- [`math.variance(xs: List): Float`](math.md#variance): How far numbers are spread: the average of the squares of how far each is from the mean.
- [`math.stddev(xs: List): Float`](math.md#stddev): The square root of the variance, which is in the same unit as the numbers.
- [`math.make_rng(seed: Int): Dict`](math.md#make_rng): Numbers that look like chance and are the same each time for the same `seed`.

## std/decimal

Exact numbers with digits behind the point, for money and everything else that is counted in tens. [More](decimal.md)

- [`decimal.Decimal(n: Int, places: Int, big: List?)`](decimal.md#decimal): An exact number.
- [`round(places: Int := 0, way: String := "half_even"): Decimal`](decimal.md#decimalround): Rounded to so many places behind the point.
- [`divide(by: Decimal | Int, places: Int, way: String := "half_even"): Decimal`](decimal.md#decimaldivide): Divided by a number, and rounded once, to so many places.
- [`fixed(places: Int, group: String := "", point: String := "."): String`](decimal.md#decimalfixed): A text with exactly so many places, for people.
- [`places(): Int`](decimal.md#decimalplaces): How many digits it has behind the point.
- [`abs(): Decimal`](decimal.md#decimalabs): The same number without its sign.
- [`sign(): Int`](decimal.md#decimalsign): -1 for a number below 0, 1 for one above, and 0 for 0.
- [`to_int(): Int`](decimal.md#decimalto_int): The same number as an Int.
- [`to_data(): String`](decimal.md#decimalto_data): Its text, which is what JSON, YAML and others write for it, without zeros at the end.
- [`to_float(): Float`](decimal.md#decimalto_float): The Float that is nearest to it.
- [`decimal.of(value: String | Int | Decimal): Decimal`](decimal.md#of): The number that a text, an Int or another Decimal stands for.
- [`decimal.from_float(value: Float | Int): Decimal`](decimal.md#from_float): The number that a Float is shown as, with the fewest digits that mean this Float.
- [`decimal.share(amount: String | Int | Decimal, weights: List, places: Int): [Decimal]`](decimal.md#share): An amount in parts that are as large as `weights` say, each with so many places, without losing or winning anything: together they are the amount.

## std/random

Numbers, choices and words that nobody can foresee. [More](random.md)

- [`random.Source(seed: Int? := none)`](random.md#source): Where chance comes from.
- [`bits(): Int`](random.md#sourcebits): A whole number from 0 to 9223372036854775807: 63 bits of chance.
- [`random.between(low: Int, high: Int): Int`](random.md#between): A whole number from `low` to `high`; both can come.
- [`random.number(low: Int | Float := 0.0, high: Int | Float := 1.0): Float`](random.md#number): A number with a fraction, from `low` on and less than `high`: from 0 to 1 if they are left out.
- [`random.chance(p: Int | Float): Bool`](random.md#chance): True `p` times out of one: `random.chance(0.25)` about every fourth time.
- [`random.pick(xs: List | String, weights: List? := none)`](random.md#pick): One item of a list, or one character of a text.
- [`random.shuffle(xs: List): List`](random.md#shuffle): The items of a list in any order, as a new list.
- [`random.sample(xs: List, n: Int): List`](random.md#sample): `n` items of a list, each at most once, in any order.
- [`random.token(n: Int := 32): String`](random.md#token): A word of `n` small letters and digits that nobody can guess: for a password, a link that is only for some, the number of a session.

## std/uuid

Names for things that nobody else gives to another thing, made without asking anybody (UUID, RFC 9562). [More](uuid.md)

- [`uuid.v4(): String`](uuid.md#v4): A UUID of chance alone: 122 bits.
- [`uuid.v7(): String`](uuid.md#v7): A UUID that begins with the time.
- [`uuid.v5(space: String, name: String): String`](uuid.md#v5): The UUID of a name: always the same for the same `space` and `name`.
- [`uuid.DNS`](uuid.md#dns): The spaces of RFC 9562 for names of computers and for addresses.
- [`uuid.URL`](uuid.md#url)
- [`uuid.parse(text: String): String`](uuid.md#parse): A UUID that somebody wrote, in the form that this module makes.
- [`uuid.is_valid(text: String): Bool`](uuid.md#is_valid): Is it a UUID in the usual form, with hyphens, in small or large letters?
- [`uuid.version(text: String): Int`](uuid.md#version): Which kind it is: 4, 5, 7 or one of the others.
- [`uuid.time_of(text: String): Int`](uuid.md#time_of): When a `v7` was made, in milliseconds since 1970.
- [`uuid.bytes_of(text: String): Bytes`](uuid.md#bytes_of): Its 16 bytes, for files and databases that keep them so.
- [`uuid.from_bytes(b: Bytes): String`](uuid.md#from_bytes): The UUID with these 16 bytes.

## std/regex

Searching texts for a pattern. [More](regex.md)

- [`regex.compile(pattern: String, options: Dict := {}): Dict`](regex.md#compile): Read a pattern once, for one that is used many times.
- [`regex.is_match(pattern: String | Dict, text: String): Bool`](regex.md#is_match): Is there a place in the text where the pattern fits?
- [`regex.find(pattern: String | Dict, text: String, from: Int := 0): Dict?`](regex.md#find): The first place where the pattern fits, or none:
- [`regex.whole(pattern: String | Dict, text: String): Dict?`](regex.md#whole): The match if the pattern fits the whole text, from its beginning to its end, or none.
- [`regex.find_all(pattern: String | Dict, text: String): [Dict]`](regex.md#find_all): All places where the pattern fits, one behind the other.
- [`regex.replace(pattern: String | Dict, text: String, by: String | Proc | Dict): String`](regex.md#replace): The text with `by` in the first place where the pattern fits.
- [`regex.replace_all(pattern: String | Dict, text: String, by: String | Proc | Dict): String`](regex.md#replace_all): The text with `by` in every place where the pattern fits.
- [`regex.split(pattern: String | Dict, text: String, most: Int := -1): [String]`](regex.md#split): The parts of the text between the places where the pattern fits.
- [`regex.escape(text: String): String`](regex.md#escape): A pattern that fits this text and nothing else: with a `\` before every sign that means something.

## std/bytes

Bytes as text (hex, Base64), and numbers in files and packets. [More](bytes.md)

- [`bytes.to_hex(b: List | String): String`](bytes.md#to_hex): Bytes as hexadecimal digits, two for each.
- [`bytes.from_hex(s: String): List`](bytes.md#from_hex): The bytes that hexadecimal digits stand for, large or small ones.
- [`bytes.base64_encode(b: List | String, url: Bool := false): String`](bytes.md#base64_encode): Bytes in Base64 (RFC 4648), with `=` at the end where it is needed: letters and digits that pass where only text may, four for three bytes.
- [`bytes.base64_decode(s: String, url: Bool := false): List`](bytes.md#base64_decode): The bytes that a text in Base64 stands for.
- [`bytes.utf8_error(b: List | String, from: Int := 0): Int`](bytes.md#utf8_error): Where bytes stop being a text in UTF-8: the place of the first one that cannot stand there, or -1 when all of them are a text.
- [`bytes.utf8_text(b: List | String): String`](bytes.md#utf8_text): The text that bytes are in UTF-8, with the sign U+FFFD, a question mark in a black diamond, in place of what is none, as browsers show it.
- [`bytes.read_u16_le(b: List, off: Int): Int`](bytes.md#read_u16_le): The number in the 2 bytes from `off` on, lowest first.
- [`bytes.read_u16_be(b: List, off: Int): Int`](bytes.md#read_u16_be): The number in the 2 bytes from `off` on, highest first.
- [`bytes.read_u32_le(b: List, off: Int): Int`](bytes.md#read_u32_le): The number in the 4 bytes from `off` on, lowest first.
- [`bytes.read_u32_be(b: List, off: Int): Int`](bytes.md#read_u32_be): The number in the 4 bytes from `off` on, highest first.
- [`bytes.read_u64_le(b: List, off: Int): Int`](bytes.md#read_u64_le): The number in the 8 bytes from `off` on, lowest first.
- [`bytes.read_u64_be(b: List, off: Int): Int`](bytes.md#read_u64_be): The number in the 8 bytes from `off` on, highest first, as `read_u64_le` has it.
- [`bytes.write_u16_le(b: List, off: Int, v: Int)`](bytes.md#write_u16_le): Put the lowest 16 bits of `v` into the 2 bytes of `b` from `off` on, lowest first.
- [`bytes.write_u16_be(b: List, off: Int, v: Int)`](bytes.md#write_u16_be): Put the lowest 16 bits of `v` into the 2 bytes of `b` from `off` on, highest first.
- [`bytes.write_u32_le(b: List, off: Int, v: Int)`](bytes.md#write_u32_le): Put the lowest 32 bits of `v` into the 4 bytes of `b` from `off` on, lowest first.
- [`bytes.write_u32_be(b: List, off: Int, v: Int)`](bytes.md#write_u32_be): Put the lowest 32 bits of `v` into the 4 bytes of `b` from `off` on, highest first.
- [`bytes.write_u64_le(b: List, off: Int, v: Int)`](bytes.md#write_u64_le): Put `v` into the 8 bytes of `b` from `off` on, lowest first.
- [`bytes.write_u64_be(b: List, off: Int, v: Int)`](bytes.md#write_u64_be): Put `v` into the 8 bytes of `b` from `off` on, highest first.
- [`bytes.u16_le(v: Int): List`](bytes.md#u16_le): The lowest 16 bits of `v` as 2 new bytes, lowest first.
- [`bytes.u16_be(v: Int): List`](bytes.md#u16_be): The lowest 16 bits of `v` as 2 new bytes, highest first.
- [`bytes.u32_le(v: Int): List`](bytes.md#u32_le): The lowest 32 bits of `v` as 4 new bytes, lowest first.
- [`bytes.u32_be(v: Int): List`](bytes.md#u32_be): The lowest 32 bits of `v` as 4 new bytes, highest first.
- [`bytes.u64_le(v: Int): List`](bytes.md#u64_le): `v` as 8 new bytes, lowest first.
- [`bytes.u64_be(v: Int): List`](bytes.md#u64_be): `v` as 8 new bytes, highest first.
- [`bytes.equal(a: List | String, b: List | String): Bool`](bytes.md#equal): Are they the same bytes?
- [`bytes.concat(chunks: List): List`](bytes.md#concat): All of these bytes and texts, one behind the other.
- [`bytes.find(haystack: List | String, needle: List | String, start: Int := 0): Int`](bytes.md#find): Where `needle` begins in `haystack`, from `start` on: an index, or -1.
- [`bytes.xor(a: List | String, b: List | String): List`](bytes.md#xor): Each byte of `a` with one of `b` in turn, by exclusive or: doing it twice gives `a` again.

## std/text

Working with whole texts: what changed between two, the words of a command line, an order for names with numbers, the word that was probably meant, sizes and times for people. [More](text.md)

- [`text.changes(old: [String], new: [String]): [Dict]`](text.md#changes): How to make `new` from `old`: a list of pieces in their order, each of which is `{kind, old, new, items}`.
- [`text.unified(old: String, new: String, options: Dict := {}): String`](text.md#unified): The changes between two texts, line by line, as `diff -u` and git show them and `patch` reads them.
- [`text.command_words(line: String): [String]`](text.md#command_words): The words of a line as a shell would see them: blanks are between words, and mean nothing in quotes and behind a backslash.
- [`text.command_line(words: [String]): String`](text.md#command_line): The line that a shell of Linux or macOS takes apart into these words again, for a command that is shown to people or given to `sh -c`.
- [`text.natural(a: String, b: String): Int`](text.md#natural): The order of names with numbers in them, as people expect it: -1 when `a` comes first, 1 when `b` does, 0 when they are the same.
- [`text.distance(a: String, b: String): Int`](text.md#distance): How many characters have to be changed, put in, left out or changed with the next one to make `b` of `a`.
- [`text.nearest(word: String, words: [String]): String?`](text.md#nearest): The one of `words` that somebody probably meant who wrote `word`, or `none` when none is near: more than two characters differ, or more than one of a word with up to three.
- [`text.indent(s: String, by: String): String`](text.md#indent): Each line that is not empty with `by` in front.
- [`text.dedent(s: String): String`](text.md#dedent): A text without the blanks that all of its lines have in front.
- [`text.size(bytes: Int): String`](text.md#size): A number of bytes for people, with three digits at most.
- [`text.to_size(s: String): Int?`](text.md#to_size): The number of bytes that such a text means, or `none` when it means none.
- [`text.duration(ms: Int): String`](text.md#duration): A length of time for people: its two largest parts, or milliseconds below a second.
- [`text.to_duration(s: String): Int?`](text.md#to_duration): The milliseconds that such a text means, or `none` when it means none.

## std/unicode

Letters of all scripts. [More](unicode.md)

- [`unicode.upper(s: String, language: String := ""): String`](unicode.md#upper): The text in capital letters.
- [`unicode.lower(s: String, language: String := ""): String`](unicode.md#lower): The text in small letters.
- [`unicode.title(s: String, language: String := ""): String`](unicode.md#title): The text with a capital letter at the beginning of each word, and small ones behind it.
- [`unicode.fold(s: String, language: String := ""): String`](unicode.md#fold): The text in a form for comparing it with others when capital and small letters are to be the same.
- [`unicode.normalize(s: String, form: String := "NFC"): String`](unicode.md#normalize): The text in a normal form, so that texts which look the same and mean the same are the same:
- [`unicode.is_normal(s: String, form: String := "NFC"): Bool`](unicode.md#is_normal): Whether the text has this form already.
- [`unicode.strip_marks(s: String): String`](unicode.md#strip_marks): The text without the marks on its letters, for file names, addresses and simple searches.
- [`unicode.category(c: String | Int): String`](unicode.md#category): The category of a character, as the two letters that Unicode has for it.
- [`unicode.is_letter(s: String | Int): Bool`](unicode.md#is_letter): Whether there is something in the text and all of it is letters, of any script.
- [`unicode.is_upper(s: String | Int): Bool`](unicode.md#is_upper): Whether all of it is capital letters.
- [`unicode.is_lower(s: String | Int): Bool`](unicode.md#is_lower): Whether all of it is small letters.
- [`unicode.is_mark(s: String | Int): Bool`](unicode.md#is_mark): Whether all of it is marks, which stand on, below or in the letter before them.
- [`unicode.is_number(s: String | Int): Bool`](unicode.md#is_number): Whether all of it is numbers: digits of any script, and characters such as "½" and "Ⅷ".
- [`unicode.is_punctuation(s: String | Int): Bool`](unicode.md#is_punctuation): Whether all of it is punctuation.
- [`unicode.is_symbol(s: String | Int): Bool`](unicode.md#is_symbol): Whether all of it is symbols: of mathematics, of money, pictures and others.
- [`unicode.is_space(s: String | Int): Bool`](unicode.md#is_space): Whether all of it is white space: spaces of any width, tabs and the ends of lines.
- [`unicode.digit(c: String | Int): Int?`](unicode.md#digit): The value of a digit, 0 to 9, in any script that writes numbers with ten digits, or none for a character that is no such digit.
- [`unicode.graphemes(s: String): [String]`](unicode.md#graphemes): The text as a list of what people see as one character, each with all that belongs to it: marks, the parts of an emoji, the two letters that make a flag, the letters of a Korean syllable.
- [`unicode.words(s: String, all: Bool := false): [String]`](unicode.md#words): The words of a text, by the rules of Unicode's annex 29.
- [`unicode.width(s: String): Int`](unicode.md#width): How many cells of a terminal the text takes.
- [`unicode.compare(a: String, b: String, options: Dict := {}): Int`](unicode.md#compare): Which of two texts comes first in a list for people: -1 for a, 1 for b, 0 when they are equal.
- [`unicode.sort_key(s: String, options: Dict := {}): String`](unicode.md#sort_key): A text that says where s belongs in that order: for two keys that were made with the same options, < and == say what compare() says of the texts.
- [`unicode.sort(items: List, options: Dict := {}): List`](unicode.md#sort): A new list with the same items in the order of compare().

## std/charset

Text that is not UTF-8: files of older programs, mails, web pages. [More](charset.md)

- [`charset.decode(b: List | String, name: String := "UTF-8", options: Dict := {}): String`](charset.md#decode): The text that bytes stand for in a character set.
- [`charset.text(b: List | String, label: String := ""): String`](charset.md#text): The text of bytes of which a stranger says that they are `label`, as in the header of a mail or a web page.
- [`charset.Decoder(name: String := "UTF-8", options: Dict := {})`](charset.md#decoder): Reads a text that comes in pieces, for files that do not fit into memory.
- [`add(b: List | String): String`](charset.md#decoderadd): The text of the next bytes, as far as it can be told.
- [`end(): String`](charset.md#decoderend): The rest of the text.
- [`charset.Reader(source: String | List | Int | Dict, name: String := "UTF-8", options: Dict := {})`](charset.md#reader): A file or connection in another character set, read as if it were UTF-8.
- [`read(most: Int := 65536): Bytes`](charset.md#readerread): Text in UTF-8, at least one byte and at most `most`; none at the end.
- [`close()`](charset.md#readerclose): Closes the source.
- [`charset.encode(text: String, name: String := "UTF-8", options: Dict := {}): Bytes`](charset.md#encode): The bytes that stand for a text in a character set.
- [`charset.guess(b: List | String, options: Dict := {}): String`](charset.md#guess): In which character set these bytes most likely are.
- [`charset.name_of(label: String): String?`](charset.md#name_of): The name that this module has for a set, or `none` for one that is not known.
- [`charset.names(): [String]`](charset.md#names): The names of all sets that are known.

## std/files

Reading and writing files, and folders with everything in them. [More](files.md)

- [`files.walk(dir: String, leave_out: Bool := false): [String]`](files.md#walk): The path of everything below the folder `dir`, each folder before what is in it, by name.
- [`files.remove_tree(path: String)`](files.md#remove_tree): Remove whatever is at `path`: a file, a link, or a folder with everything in it.
- [`files.save(path: String, data: List | String | Proc)`](files.md#save): Write a whole file: a text, or a byte list.
- [`files.add_to(path: String, data: List | String)`](files.md#add_to): Add a text or bytes to the end of a file.
- [`files.lines(path: String): [String]`](files.md#lines): The lines of a text file, without what ends them.
- [`files.each_line(path: String, fn: Proc | Dict)`](files.md#each_line): Give `fn` one line after the other.
- [`files.read_bytes(path: String): Bytes`](files.md#read_bytes): All bytes of a file, as a byte list.
- [`files.copy(from: String, to: String)`](files.md#copy): Copy a file, or a folder with everything in it.
- [`files.matching(dir: String, pattern: String): [String]`](files.md#matching): Everything below the folder `dir` whose name looks like `pattern`: `*` stands for any characters, `?` for one, `[a-c]` for one of these.
- [`files.temp_dir(name: String := "omg"): String`](files.md#temp_dir): A new empty folder for files that nobody needs for long, which only this user can look into.
- [`files.home(): String`](files.md#home): The folder of the user who runs this program.
- [`files.data_dir(name: String): String`](files.md#data_dir): The folder in which the program `name` keeps what it has to remember, as it is usual on this system.

## std/io

Reading and writing piece by piece. [More](io.md)

- [`io.Reader(source: String | List | Int | Dict, size: Int := 65536)`](io.md#reader): Gives the lines or bytes of a source one after the other.
- [`read(most: Int := 65536): Bytes`](io.md#readerread): What is there, at most `most` bytes, without waiting for more than some.
- [`line(most: Int? := none): String?`](io.md#readerline): The next line as a text, without what ends it (`\n` or `\r\n`), or `none` at the end.
- [`each_line(fn: Proc | Dict)`](io.md#readereach_line): Call `fn` with one line after the other.
- [`until(mark: Int | String | List, most: Int? := none): Bytes?`](io.md#readeruntil): The bytes up to a mark (a byte, a text or bytes), which is taken as well and is not among them.
- [`exactly(count: Int): Bytes?`](io.md#readerexactly): So many bytes, for formats where a length comes first.
- [`peek(count: Int := 1): Bytes`](io.md#readerpeek): The next `count` bytes, which stay there to be read.
- [`skip(count: Int): Int`](io.md#readerskip): Leave out `count` bytes.
- [`ended(): Bool`](io.md#readerended): Is nothing left?
- [`rest(): Bytes`](io.md#readerrest): All that is left, as bytes.
- [`text(): String`](io.md#readertext): All that is left, as a text.
- [`close()`](io.md#readerclose): Closes what is read from, too.
- [`io.Writer(target: String | List | Int | Dict | None := none, mode: String := "w", size: Int := 65536)`](io.md#writer): Collects what is written and passes it on in large pieces.
- [`write(data: String | List)`](io.md#writerwrite): Write a text (its UTF-8) or bytes.
- [`line(text: String := "")`](io.md#writerline): Write a text and `\n`.
- [`flush()`](io.md#writerflush): Pass on all that waits here.
- [`bytes(): Bytes`](io.md#writerbytes): What was written to memory.
- [`text(): String`](io.md#writertext): The same as a text.
- [`close()`](io.md#writerclose): Writes what waits and closes what is written to.
- [`io.copy(source: String | List | Int | Dict, target: String | List | Int | Dict): Int`](io.md#copy): Everything that is left in `source`, to `target`.
- [`io.input(): Reader`](io.md#input): The input of this program: what another program sends it, or what somebody types.

## std/path

Taking paths of files apart and putting them together. [More](path.md)

- [`path.is_abs(p: String): Bool`](path.md#is_abs): Does this path begin at the top, with `/`?
- [`path.normalize(p: String): String`](path.md#normalize): The same path written in the shortest way: without `.`, `..`, doubled separators and one at the end.
- [`path.join(a: String, b: String): String`](path.md#join): Two parts of a path put together.
- [`path.join_all(parts: [String]): String`](path.md#join_all): Any number of parts put together.
- [`path.dirname(p: String): String`](path.md#dirname): The folder that a path is in.
- [`path.basename(p: String): String`](path.md#basename): The last part of a path: the name without the folder.
- [`path.ext(p: String): String`](path.md#ext): The ending of the name, with its dot, or "" if it has none.
- [`path.stem(p: String): String`](path.md#stem): The name without its ending.
- [`path.with_ext(p: String, new_ext: String): String`](path.md#with_ext): The same path with another ending.
- [`path.split_parts(p: String): [String]`](path.md#split_parts): All parts of a path.
- [`path.matches(name: String, pattern: String): Bool`](path.md#matches): Does a name look like `pattern`?

## std/cli

What a program is told on the command line. [More](cli.md)

- [`cli.warn(text: String)`](cli.md#warn): A line for the person who started the program: a warning, a mistake, how far it is.
- [`cli.Program(name: String, about: String := "", version: String? := none)`](cli.md#program): A program, or one of its commands: `cli.Program("tasks", "Keep a list of things to do", "1.0")`.
- [`flag(name: String, help: String := "", options: Dict := {})`](cli.md#programflag): Something that is switched on by its name: `--loud`.
- [`option(name: String, help: String := "", options: Dict := {})`](cli.md#programoption): Something with a value: `--port 8080`.
- [`argument(name: String, help: String := "", options: Dict := {})`](cli.md#programargument): Something without a name in front, told by its place: `greet Ada`.
- [`command(name: String, help: String := "", options: Dict := {}): Program`](cli.md#programcommand): A command, as `add` in `tasks add milk`.
- [`read(words: [String] := args[1:]): Dict`](cli.md#programread): The values for the words with which this program was started.
- [`parse(words: [String]): Dict?`](cli.md#programparse): The same for any list of words, without ending the program: a mistake is a ValueError with the text of the message, and for `--help` and `--version` it gives none.
- [`help(): String`](cli.md#programhelp): The text that `--help` shows.
- [`cli.make_parser(name: String?, description: String?): Dict`](cli.md#make_parser): The way from before `Program`; it keeps working.

## std/term

Colours, tables and questions in a terminal. [More](term.md)

- [`term.is_terminal(stream: Int := 1): Bool`](term.md#is_terminal): Is this stream a terminal, and not a file or a pipe?
- [`term.size(): Dict`](term.md#size): How many rows and columns of text fit into the terminal: 24 and 80 where there is none.
- [`term.use_color(on: Bool? := none): Bool`](term.md#use_color): Does `paint` give colours?
- [`term.paint(text: String, how: String): String`](term.md#paint): A text in a colour.
- [`term.plain(text: String): String`](term.md#plain): A text without colours and other commands for the terminal.
- [`term.width(text: String): Int`](term.md#width): How many columns a text takes in a terminal.
- [`term.pad(text: String, columns: Int, side: String := "left"): String`](term.md#pad): A text with blanks up to `columns` columns.
- [`term.table(rows: List, options: Dict := {}): String`](term.md#table): Rows of values as a text in columns.
- [`term.ask(question: String, other: String := ""): String`](term.md#ask): Ask something and give back what is typed, without blanks around it.
- [`term.confirm(question: String, other: Bool := false): Bool`](term.md#confirm): Ask something that is answered with yes or no, as often as it takes.
- [`term.choose(question: String, things: List)`](term.md#choose): Ask for one of several things: they are listed with a number each, and the number is typed.
- [`term.secret(question: String): String?`](term.md#secret): Ask for a password: what is typed is not shown.
- [`term.Progress(total: Int, label: String := "")`](term.md#progress): A line that shows how far something long has come.
- [`step(what: String := "", by: Int := 1)`](term.md#progressstep): One more is done, or `by`.
- [`end()`](term.md#progressend): Take the line away.

## std/process

Run other programs, feed them, and keep what they say. [More](process.md)

- [`process.pipeline(commands: [[String]], options: Dict := {}): Dict`](process.md#pipeline): Run several programs at once, each reading what the one before it writes, as `a | b | c` does in a shell.
- [`process.run(argv: [String], options: Dict := {}): Dict`](process.md#run): Run one program and wait for it.
- [`process.text(argv: [String], options: Dict := {}): String`](process.md#text): What a program says, without the ends of lines behind it, as `$(...)` in a shell.

## std/log

What a program tells about its work, for whoever runs it. [More](log.md)

- [`log.Logger(place: Dict, fields: Dict := {}, level: String? := none)`](log.md#logger): What writes lines that all have some fields.
- [`with(fields: Dict, level: String? := none): Logger`](log.md#loggerwith): A logger with these fields as well, and with a level of its own if one is given.
- [`enabled(level: String): Bool`](log.md#loggerenabled): Is a line of this level written?
- [`close()`](log.md#loggerclose): Closes the file of `log.open`.
- [`log.setup(options: Dict := {})`](log.md#setup): Say what is written, how and where.
- [`log.open(options: Dict): Logger`](log.md#open): A second log, which has nothing to do with the first, such as one line for each request of a server.
- [`log.debug(message: String, fields: Dict := {})`](log.md#debug): What only somebody who looks for a mistake wants to know.
- [`log.info(message: String, fields: Dict := {})`](log.md#info): What happened, and was to be expected.
- [`log.warn(message: String, fields: Dict := {})`](log.md#warn): What somebody should look at, although it went on.
- [`log.error(message: String, fields: Dict := {})`](log.md#error): What did not work.
- [`log.with(fields: Dict, level: String? := none): Logger`](log.md#with): A logger that writes these fields in each line, for one module or one request.
- [`log.enabled(level: String): Bool`](log.md#enabled): Is a line of this level written?

## std/config

The settings of a program: what is usual, a file, and the environment, which wins. [More](config.md)

- [`config.Value(kind: String | Dict, options: Dict)`](config.md#value): What is known about one setting.
- [`config.value(kind: String, options: Dict := {}): Value`](config.md#value-1): One setting of a shape, when its usual value does not say enough.
- [`config.load(shape: Dict, options: Dict := {}): Dict`](config.md#load): The settings of a program, as a dict that looks like the shape.
- [`config.show(shape: Dict, settings: Dict): Dict`](config.md#show): The settings with `***` in place of each secret that is not empty, to write them into a log.
- [`config.describe(shape: Dict, env: String? := none): String`](config.md#describe): A text for people with all settings, one in a line, for `--help`: the name, the variable of the environment when `env` is given, what is needed, what is usual, and `about`.
- [`config.parse_env(text: String): {String}`](config.md#parse_env): The variables of a file such as `.env`, which many programs read:

## std/errors

Taking an error apart. [More](errors.md)

- [`errors.kind(err: String): String`](errors.md#kind): The kind of an error with all its parts, `""` when the text does not begin with one.
- [`errors.group(err: String): String`](errors.md#group): The first name of the kind.
- [`errors.text(err: String): String`](errors.md#text): What happened, without the kind in front.
- [`errors.is_kind(err: String, wanted: String): Bool`](errors.md#is_kind): Would `except _: wanted` take the error?
- [`errors.again(err: String, doing: String)`](errors.md#again): Raise a caught error once more, with what the program was doing in front of its text.

## std/test

Checks for your own programs. [More](test.md)

- [`test.eq(actual, expected, label := none)`](test.md#eq): Is this value `expected`?
- [`test.ne(actual, unexpected, label := none)`](test.md#ne): Is this value anything but `unexpected`?
- [`test.check(cond, label := none)`](test.md#check): Is `cond` true?
- [`test.approx(actual: Int | Float, expected: Int | Float, eps: Int | Float := 0.000000001, label := none)`](test.md#approx): Do two numbers differ by `eps` at most?
- [`test.raises(fn: Proc | Dict, kind: String := "", label := none): String`](test.md#raises): Does calling `fn` raise an error of this kind, or any if none is named?
- [`test.skip(why: String)`](test.md#skip): Leave the test that is running, because it cannot be done here.
- [`test.run(module: Dict, only: String := "", all: Bool := false, before: Proc? := none): Dict`](test.md#run): Run the tests of a module: each proc whose name begins with `test_`, or only those with `only` in their names.
- [`test.suite(name: String): Dict`](test.md#suite): The other way, for a program that is its own test: a set of checks that are counted, and go on after one that does not hold.

## std/time

Dates, times of day and time zones. [More](time.md)

- [`time.SECOND`](time.md#second): So many milliseconds has a second, and the others below accordingly.
- [`time.MINUTE`](time.md#minute): Milliseconds.
- [`time.HOUR`](time.md#hour): Milliseconds.
- [`time.DAY`](time.md#day): Milliseconds.
- [`time.WEEK`](time.md#week): Milliseconds.
- [`time.MONTHS`](time.md#months): The names of the months, in English.
- [`time.DAYS`](time.md#days): The names of the days, Sunday first, in English.
- [`time.days_of(year: Int, month: Int, day: Int): Int`](time.md#days_of): How many days a date is behind the first of January 1970, or below 0 before it.
- [`time.date_of(days: Int): [Int]`](time.md#date_of): The way back: `[year, month, day]`.
- [`time.is_leap(year: Int): Bool`](time.md#is_leap): Does the year have a 29th of February?
- [`time.days_in(year: Int, month: Int): Int`](time.md#days_in): How many days a month has.
- [`time.weekday_of(days: Int): Int`](time.md#weekday_of): The day of the week for a number of days since 1970.
- [`time.is_zone(name: String): Bool`](time.md#is_zone): Is this a zone, so that nothing here raises because of it?
- [`time.zone_names(): [String]`](time.md#zone_names): The names of all places, in the order of the alphabet: "Africa/Abidjan" and so on.
- [`time.fields(ms: Int, zone: String := ""): Dict`](time.md#fields): What a clock and a calendar show at a moment: `{year, month, day, hour, minute, second, ms, weekday, yearday, offset, zone}`.
- [`time.moment(what: Dict, zone: String := ""): Int`](time.md#moment): The way back: the moment when a clock and a calendar show this.
- [`time.date(year: Int, month: Int, day: Int, zone: String := ""): Int`](time.md#date): Midnight before a day.
- [`time.add(ms: Int, much: Dict, zone: String := ""): Int`](time.md#add): A moment so much later, or earlier for numbers below 0: `{years, months, weeks, days, hours, minutes, seconds, ms}`, any of them.
- [`time.days_between(from: Int, to: Int, zone: String := ""): Int`](time.md#days_between): How many midnights are between two moments, below 0 when `to` is earlier.
- [`time.start_of(ms: Int, unit: String, zone: String := ""): Int`](time.md#start_of): The beginning of the "year", "month", "week" (its Monday), "day", "hour" or "minute" that a moment is in.
- [`time.week_of(ms: Int, zone: String := ""): [Int]`](time.md#week_of): The number of a week as calendars in Europe have it (ISO 8601), and the year that the week belongs to: `[year, week]`.
- [`time.format(ms: Int, pattern: String, zone: String := ""): String`](time.md#format): A moment as text.
- [`time.iso(ms: Int, zone: String := "UTC"): String`](time.md#iso): A moment as ISO 8601 and RFC 3339 have it, with `.123` behind the seconds where there are milliseconds.
- [`time.parse(text: String, zone: String := ""): Int`](time.md#parse): The moment that a text means as ISO 8601 and RFC 3339 write it: "2026-12-26", "2026-12-26 09:30", "2026-12-26T09:30:15.250+01:00".
- [`time.parse_as(text: String, pattern: String, zone: String := ""): Int`](time.md#parse_as): The moment that a text means that is written after a pattern of `format`.

## std/zones

The rules of the world's time zones, for `std/time`. [More](zones.md)

- [`zones.rule_of(name)`](zones.md#rule_of): The rule for a name, or "".
- [`zones.names()`](zones.md#names): All names, in the order of the alphabet.

## std/json

Reading and writing JSON (RFC 8259). [More](json.md)

- [`json.parse(text: String, options: Dict := {})`](json.md#parse): The value that a text in JSON stands for.
- [`json.stringify(val): String`](json.md#stringify): A value as JSON on one line, without blanks: to send, or for a file with one value on each line.
- [`json.pretty(val, indent_spaces: Int := 2): String`](json.md#pretty): A value as JSON that people like to read: each thing on a line of its own, `indent_spaces` further in for each level.

## std/yaml

The settings of many other programs, and any data that people should be able to read (YAML 1.2). [More](yaml.md)

- [`yaml.parse(text: String, options: Dict := {})`](yaml.md#parse): The value in a text.
- [`yaml.parse_all(text: String, options: Dict := {}): List`](yaml.md#parse_all): A list with the value of each document in a text.
- [`yaml.stringify(value): String`](yaml.md#stringify): The text for a value: a line for each key and each item, in their order, with two spaces for each level.
- [`yaml.stringify_all(values: List): String`](yaml.md#stringify_all): The text for several documents, each behind a line `---`.

## std/toml

Settings that people write by hand (TOML 1.0). [More](toml.md)

- [`toml.parse(text: String): Dict`](toml.md#parse): The dict that a text in TOML stands for: a dict in it for each `[name]`, a list of dicts for `[[name]]`.
- [`toml.stringify(tbl): String`](toml.md#stringify): A dict as TOML, that `parse` makes the same dict of: first what is simple, then a `[section]` for each dict in it and `[[name]]` for each dict of a list.

## std/ini

Settings in lines with `name = value` below `[section]`, as many programs have them. [More](ini.md)

- [`ini.parse(text: String, options: Dict := {}): Dict`](ini.md#parse): The settings: names above the first section stand in the dict itself, and each section is a dict in it.
- [`ini.stringify(settings: Dict): String`](ini.md#stringify): The text for settings: first what stands in the dict itself, then a section for each dict in it.

## std/csv

Tables as text, as spreadsheets save and open them (CSV, RFC 4180). [More](csv.md)

- [`csv.parse(text: String, options: Dict := {}): [[String]]`](csv.md#parse): The rows of a table, each a list of texts.
- [`csv.parse_dicts(text: String, options: Dict := {}): [{String}]`](csv.md#parse_dicts): A table whose first row has the names of the columns: a dict for each of the other rows.
- [`csv.Reader(source: String | List | Int | Dict, options: Dict := {})`](csv.md#reader): A table that is read row by row, so that it may be larger than the memory.
- [`next(): [String] | None`](csv.md#readernext): The next row, or `none` behind the last one.
- [`next_dict(): {String} | None`](csv.md#readernext_dict): The next row as a dict, or `none`.
- [`close()`](csv.md#readerclose): Closes the file, when a path was given.
- [`csv.each(source: String | List | Int | Dict, fn: Proc | Dict, options: Dict := {})`](csv.md#each): Call `fn` with one row after the other of a table that may be larger than the memory.
- [`csv.each_dict(source: String | List | Int | Dict, fn: Proc | Dict, options: Dict := {})`](csv.md#each_dict): As `each`, with a dict for each row, as `parse_dicts` makes them.
- [`csv.stringify(rows: [List], options: Dict := {}): String`](csv.md#stringify): Rows as text, without a line end behind the last one.
- [`csv.stringify_dicts(dicts: [Dict], options: Dict := {}): String`](csv.md#stringify_dicts): Dicts as a table whose first row has the names of the columns: all keys, in the order in which they are met.
- [`csv.parse_with_delim(text: String, delim: String): [[String]]`](csv.md#parse_with_delim): The rows of a table with `delim` between the fields.
- [`csv.parse_dicts_with_delim(text: String, delim: String): [{String}]`](csv.md#parse_dicts_with_delim): As `parse_dicts`, with `delim` between the fields.
- [`csv.stringify_with_delim(rows: [List], delim: String): String`](csv.md#stringify_with_delim): As `stringify`, with `delim` between the fields.

## std/crypto

Secrets kept, checksums, and proof that a message is from somebody who knows a key. [More](crypto.md)

- [`crypto.hash(name: String, data: List | String): Bytes`](crypto.md#hash): The digest `name` of `data`, as bytes.
- [`crypto.hash_hex(name: String, data: List | String): String`](crypto.md#hash_hex): The same in hexadecimal digits, as `md5sum`, `sha1sum` and the others write it.
- [`crypto.sha256(data: List | String): Bytes`](crypto.md#sha256): The SHA-256 (FIPS 180-4) of a text or of bytes: 32 bytes.
- [`crypto.sha256_hex(data: List | String): String`](crypto.md#sha256_hex): The same as 64 hexadecimal digits, as `sha256sum` writes it.
- [`crypto.Digest(name: String, options: Dict := {})`](crypto.md#digest): A digest of data that comes in pieces: a large file, or what goes over a line.
- [`add(data: List | String, from: Int := 0, to: Int | None := none)`](crypto.md#digestadd): Takes `data`, or the part of it from the place `from` up to `to`, which is not in it.
- [`end(): Bytes`](crypto.md#digestend): The digest of all that has come until now, as bytes.
- [`end_hex(): String`](crypto.md#digestend_hex): The same in hexadecimal digits.
- [`copy(): Digest`](crypto.md#digestcopy): A second one that has taken the same until now.
- [`crypto.hmac(name: String, key: List | String, data: List | String): Bytes`](crypto.md#hmac): The HMAC (RFC 2104) of `data`: bytes that only somebody can make who knows `key`.
- [`crypto.hmac_hex(name: String, key: List | String, data: List | String): String`](crypto.md#hmac_hex): The same in hexadecimal digits.
- [`crypto.hmac_sha256(key: List | String, data: List | String): Bytes`](crypto.md#hmac_sha256): The HMAC-SHA256 of `data`: 32 bytes that only somebody can make who knows `key`, which is a secret of 32 bytes by chance.
- [`crypto.hmac_sha256_hex(key: List | String, data: List | String): String`](crypto.md#hmac_sha256_hex): The same as 64 hexadecimal digits.
- [`crypto.constant_time_eq(a: List | String, b: List | String): Bool`](crypto.md#constant_time_eq): Are they the same bytes?
- [`crypto.hkdf_extract(name: String, salt: List | String, key: List | String): Bytes`](crypto.md#hkdf_extract): The first half of HKDF (RFC 5869): what is by chance in `key`, which may be long and uneven, gathered in one digest named `name`.
- [`crypto.hkdf_expand(name: String, key: List | String, info: List | String, count: Int): Bytes`](crypto.md#hkdf_expand): The second half of HKDF: `count` bytes made from `key`, which is what `hkdf_extract` gave.
- [`crypto.pbkdf2(name: String, password: List | String, salt: List | String, turns: Int, count: Int): Bytes`](crypto.md#pbkdf2): PBKDF2 (RFC 8018): a key of `count` bytes from a password, by hashing again and again.
- [`crypto.password_hash(password: String, turns: Int := _PASSWORD_TURNS): String`](crypto.md#password_hash): What to keep of a password, so that `password_check` can tell later whether somebody knows it.
- [`crypto.password_check(password: String, kept: String?, turns: Int := _PASSWORD_TURNS): Bool`](crypto.md#password_check): Is it the password of which `password_hash` gave `kept`?
- [`crypto.password_is_old(kept: String): Bool`](crypto.md#password_is_old): Was `kept` made with fewer turns than `password_hash` takes today, or in an older way?
- [`crypto.encrypt(key, data: List | String, extra: List | String := ""): Bytes`](crypto.md#encrypt): `data` so that only somebody with the same `key` can read it, and that every change shows.
- [`crypto.decrypt(key, data: List | String, extra: List | String := ""): Bytes`](crypto.md#decrypt): The data that `encrypt` was given, as bytes.
- [`crypto.Cipher(name: String, key)`](crypto.md#cipher): A cipher for protocols and files that say themselves what the nonce is.
- [`encrypt(nonce: List | String, data: List | String, extra: List | String := ""): Bytes`](crypto.md#cipherencrypt): The bytes of `data`, encrypted, and behind them the 16 of the proof.
- [`decrypt(nonce: List | String, data: List | String, extra: List | String := ""): Bytes`](crypto.md#cipherdecrypt): The bytes that were given to `encrypt`.
- [`encrypt_in(nonce: List | String, b: Bytes, from: Int, count: Int, extra: List | String := "")`](crypto.md#cipherencrypt_in): The same where the bytes are: `count` of them in `b` from the place `from`, and the proof goes into the 16 behind them.
- [`decrypt_in(nonce: List | String, b: Bytes, from: Int, count: Int, extra: List | String := ""): Bool`](crypto.md#cipherdecrypt_in): And back: was everything right?
- [`crypto.Aes(key, mode: String, iv: List | String | None := none)`](crypto.md#aes): AES (FIPS 197) by itself, for formats and protocols that ask for it.
- [`begin(iv: List | String)`](crypto.md#aesbegin): Begins again with another `iv`, with the same key.
- [`encrypt(data: List | String): Bytes`](crypto.md#aesencrypt): `data`, encrypted: as many bytes.
- [`decrypt(data: List | String): Bytes`](crypto.md#aesdecrypt): And back.
- [`crypto.cmac(key, data: List | String): Bytes`](crypto.md#cmac): CMAC with AES (RFC 4493): 16 bytes that only somebody can make who knows `key`.
- [`crypto.crc32(data: List | String, sum: Int := 0): Int`](crypto.md#crc32): The CRC-32 of zip, gzip and PNG: a number from 0 to 4294967295.
- [`crypto.fnv1a_64(data: List | String): Int`](crypto.md#fnv1a_64): FNV-1a with 64 bits, a quick number to sort things into groups by.

## std/html

HTML, read as a browser reads it. [More](html.md)

- [`html.escape(s: String): String`](html.md#escape): The text with & < > " and ' written so that they mean nothing in HTML.
- [`html.unescape(s: String): String`](html.md#unescape): The text that a piece of HTML without tags stands for: &amp; and the 2,230 other names of the HTML standard, and numbers as in &#233; and &#xE9;.
- [`html.Node(kind: String, name: String := "", attributes: Dict? := none, value: String := "")`](html.md#node): A piece of a page: an element, a text and so on. parse() makes them, and a program can make some itself and put them into a tree.
- [`get(name: String, other: Any := none): Any`](html.md#nodeget): The value of an attribute, or `other` when there is none of that name.
- [`text(): String`](html.md#nodetext): All the text in it, put together as it is, also that of scripts and styles.
- [`find(selector: String): Node?`](html.md#nodefind): The first element in it that a selector fits, or none.
- [`find_all(selector: String): [Node]`](html.md#nodefind_all): All elements in it that a selector fits, in the order of the page.
- [`matches(selector: String): Bool`](html.md#nodematches): Does a selector fit this element?
- [`html(): String`](html.md#nodehtml): The node as HTML, with everything in it. parse() makes the same tree of that again, but for the few that no HTML stands for: a <p> in a <p>, which a program can make, or an element with a <plaintext> in it, which nothing can end.
- [`inner_html(): String`](html.md#nodeinner_html): What is in the node as HTML, without its own tags.
- [`add(child: Node | String, before: Node? := none): Node`](html.md#nodeadd): Put a node into this one, at the end or in front of `before`, one of its children.
- [`remove(): Node`](html.md#noderemove): Take the node out of the tree that it is in, with everything in it.
- [`html.parse(source: String | Bytes, options: Dict := {}): Node`](html.md#parse): The tree of a page, as a browser would build it.
- [`html.text_of(source: Node | String, options: Dict := {}): String`](html.md#text_of): What there is to read in a page or in a part of one, as plain text: for a search, or for a mail that is sent as text too.
- [`html.TAGS`](html.md#tags): What clean() allows without other options: the elements, their attributes ("*" is any element) and the beginnings of addresses.
- [`html.ATTRIBUTES`](html.md#attributes)
- [`html.SCHEMES`](html.md#schemes)
- [`html.clean(source: String, options: Dict := {}): String`](html.md#clean): HTML from somebody else, a comment or a mail, with nothing left in it but what is allowed: no scripts, no styles, nothing that happens on a click, and only addresses that are harmless.

## std/xml

XML, read and written: feeds, maps of sites, drawings, answers of older services, and the files inside of documents. [More](xml.md)

- [`xml.Reader(source: String | List | Int | Dict, options: Dict := {})`](xml.md#reader): Goes through XML from the front to the end, in any size: a file, a connection, bytes.
- [`next(): String?`](xml.md#readernext): Go on to what comes next.
- [`get(name: String, other: Any := none): Any`](xml.md#readerget): The value of an attribute of the element that began just now, or `other`.
- [`attributes(): {String}`](xml.md#readerattributes): All attributes of the element that began just now.
- [`text(): String`](xml.md#readertext): The text that it stands at, "" at a start or an end.
- [`read_text(): String`](xml.md#readerread_text): All the text in the element that began just now, also that of the elements in it, up to its end.
- [`read(): Element`](xml.md#readerread): The element that began just now with all that is in it, up to its end.
- [`skip()`](xml.md#readerskip): Go to the end of the element that began just now.
- [`line(): Int`](xml.md#readerline): The line in which what it stands at begins, from 1 on.
- [`close()`](xml.md#readerclose): Closes the file, when a path was given.
- [`xml.Element(name: String, attributes: Dict? := none, children: List | String | Element := [])`](xml.md#element): An element with all that is in it. parse() makes them, and a program can make its own.
- [`get(name: String, other: Any := none): Any`](xml.md#elementget): The value of an attribute, or `other` when there is none of that name.
- [`text(): String`](xml.md#elementtext): All the text in it, also that of the elements in it.
- [`find(way: String): Element?`](xml.md#elementfind): The first element in this one that a way leads to, or none.
- [`find_all(way: String): [Element]`](xml.md#elementfind_all): All elements in this one that a way leads to, in the order of the file.
- [`text_at(way: String, other: Any := none): Any`](xml.md#elementtext_at): The text of the first element that a way leads to, or `other` when there is none.
- [`add(child: Element | String): Element`](xml.md#elementadd): Put an element or a text into this one, at its end.
- [`xml(options: Dict := {}): String`](xml.md#elementxml): The element as XML, without `<?xml ...?>` in front of it.
- [`xml.parse(text: String | List, options: Dict := {}): Element`](xml.md#parse): The tree of a text: its outermost element.
- [`xml.each(source: String | List | Int | Dict, way: String, fn: Proc | Dict, options: Dict := {})`](xml.md#each): Reads XML of any size and calls `fn` with each element that `way` leads to, one after the other, without keeping them.
- [`xml.stringify(e: Element, options: Dict := {}): String`](xml.md#stringify): An element with all that is in it as a file: a text that parse() reads again as the same.
- [`xml.Writer(target: String | List | Int | Dict | None := none, options: Dict := {})`](xml.md#writer): Writes XML from the front to the end, for a file that is larger than the memory, or without a tree.
- [`start(name: String, attributes: Dict? := none)`](xml.md#writerstart): Begin an element.
- [`text(s: String)`](xml.md#writertext): A text in the element that is open.
- [`end()`](xml.md#writerend): End the element that was begun last.
- [`element(name: String, attributes: Dict? := none, text: String := "")`](xml.md#writerelement): An element with nothing but a text in it, or with nothing at all.
- [`comment(text: String)`](xml.md#writercomment): A comment.
- [`add(e: Element | String)`](xml.md#writeradd): An element with all that is in it, or a text.
- [`xml(): String`](xml.md#writerxml): All that was written, with the elements ended that are still open.
- [`flush()`](xml.md#writerflush): Pass on to the file what was written so far.
- [`close()`](xml.md#writerclose): End all elements that are still open, and close the file.

## std/template

Texts with places to fill in, for web pages, mails and configuration files. [More](template.md)

- [`template.Safe(text: String, sure: Bool := true)`](template.md#safe): HTML that is right as it is: `text` is not escaped. safe() makes one.
- [`template.safe(text: String): Safe`](template.md#safe-1): A text that is HTML already, for the data of a template: it is written as it is.
- [`template.Template(text: String, options: Dict)`](template.md#template): A template that was read. compile() and Loader.load() make them.
- [`render(data: Dict := {}): String`](template.md#templaterender): The text with everything filled in.
- [`template.compile(text: String, options: Dict := {}): Template`](template.md#compile): Read a template, to fill it in later and perhaps many times.
- [`template.render(text: String, data: Dict := {}, options: Dict := {}): String`](template.md#render): Fill in a text at once.
- [`template.Loader(source: String | Dict | Proc, options: Dict := {})`](template.md#loader): Templates that belong together, by their names: a folder, a dict of texts, or a proc that gives the text of a name, or none.
- [`get(name: String): Template?`](template.md#loaderget): The template of that name, or none when there is none.
- [`load(name: String): Template`](template.md#loaderload): The same, and a ValueError when there is none.
- [`render(name: String, data: Dict := {}): String`](template.md#loaderrender): Load a template and fill it in.

## std/tar

Archives as tar makes them: folders and files in one file, for backups, packages and containers. [More](tar.md)

- [`tar.Entry(name: String, about: Dict := {})`](tar.md#entry): One thing in an archive.
- [`tar.Reader(source: String | List | Int | Dict, options: Dict := {})`](tar.md#reader): Goes through an archive.
- [`next(): Entry?`](tar.md#readernext): Go to the next entry, and give it.
- [`read(most: Int := 65536): Bytes`](tar.md#readerread): What is in the entry, at most `most` bytes at once, and nothing at its end.
- [`rest(most: Int? := none): Bytes`](tar.md#readerrest): All that is left in the entry.
- [`text(most: Int? := none): String`](tar.md#readertext): The same as a text.
- [`close()`](tar.md#readerclose): Closes what is read from, too.
- [`tar.entries(source: String | List | Int | Dict): [Entry]`](tar.md#entries): All entries of an archive, without what is in them.
- [`tar.unpack(source: String | List | Int | Dict, folder: String, options: Dict := {}): Int`](tar.md#unpack): Take everything out of an archive and put it below `folder`, which is made if it is not there.
- [`tar.Writer(target: String | List | Int | Dict | None := none, options: Dict := {})`](tar.md#writer): Makes an archive.
- [`add(path: String, name: String? := none)`](tar.md#writeradd): Add what is at `path` on the disk: a file, a link, or a folder with everything in it.
- [`save(name: String, data: String | List, about: Dict := {})`](tar.md#writersave): Add a file that is not on the disk: a text, or bytes.
- [`put(entry: Entry, source: List | Int | Dict | None := none)`](tar.md#writerput): Add an entry as it is.
- [`flush()`](tar.md#writerflush): Pass on what was written so far.
- [`bytes(): Bytes`](tar.md#writerbytes): The archive, when it is made in memory.
- [`close()`](tar.md#writerclose): Write the end, and close what is written to.
- [`tar.pack(from: String | [String], to: String | List | Int | Dict, options: Dict := {})`](tar.md#pack): Make an archive out of a file, a folder with everything in it, or a list of such paths.

## std/gzip

Files made smaller as gzip does it (RFC 1952), which every system and every web server understands. [More](gzip.md)

- [`gzip.pack(data: [Int], level: Int := 6): Bytes`](gzip.md#pack): The bytes made smaller.
- [`gzip.unpack(data: [Int], most: Int? := none): Bytes`](gzip.md#unpack): The bytes that were packed.
- [`gzip.Packer(level: Int := 6)`](gzip.md#packer): Makes bytes smaller that come in pieces.
- [`add(data: [Int]): Bytes`](gzip.md#packeradd): Takes the next bytes, and gives what is ready, which often is nothing.
- [`flush(): Bytes`](gzip.md#packerflush): Gives all that is needed to unpack what was added so far, at the cost of a few bytes.
- [`end(): Bytes`](gzip.md#packerend): Gives the end of the file.
- [`gzip.Unpacker(most: Int? := none)`](gzip.md#unpacker): Unpacks a file that comes in pieces.
- [`add(data: [Int]): Bytes`](gzip.md#unpackeradd): Takes the next bytes, and gives what they make known.
- [`end()`](gzip.md#unpackerend): Says that nothing more comes.

## std/zstd

Files made smaller as zstd does it (Zstandard, RFC 8878): newer than gzip, and faster for the same size, above all where they are unpacked. [More](zstd.md)

- [`zstd.pack(data: [Int], level: Int := 3, sum: Bool := true): Bytes`](zstd.md#pack): The bytes made smaller.
- [`zstd.unpack(data: [Int], most: Int? := none): Bytes`](zstd.md#unpack): The bytes that were packed.
- [`zstd.Packer(level: Int := 3, sum: Bool := true)`](zstd.md#packer): Makes bytes smaller that come in pieces.
- [`add(data: [Int]): Bytes`](zstd.md#packeradd): Takes the next bytes, and gives what is ready, which often is nothing.
- [`flush(): Bytes`](zstd.md#packerflush): Gives all that is needed to unpack what was added so far, at the cost of a few bytes.
- [`end(): Bytes`](zstd.md#packerend): Gives the end of the file.
- [`zstd.Unpacker(most: Int? := none)`](zstd.md#unpacker): Unpacks a file that comes in pieces.
- [`add(data: [Int]): Bytes`](zstd.md#unpackeradd): Takes the next bytes, and gives what they make known: every block that is there as a whole.
- [`end()`](zstd.md#unpackerend): Says that nothing more comes.

## std/zlib

Making bytes smaller, with a sum behind them (RFC 1950), as PNG and PDF files and Git have it. [More](zlib.md)

- [`zlib.pack(data: [Int], level: Int := 6): Bytes`](zlib.md#pack): The bytes made smaller.
- [`zlib.unpack(data: [Int], most: Int? := none): Bytes`](zlib.md#unpack): The bytes that were packed.
- [`zlib.Packer(level: Int := 6)`](zlib.md#packer): Makes bytes smaller that come in pieces.
- [`add(data: [Int]): Bytes`](zlib.md#packeradd): Takes the next bytes, and gives what is ready, which often is nothing.
- [`flush(): Bytes`](zlib.md#packerflush): Gives all that is needed to unpack what was added so far, at the cost of a few bytes.
- [`end(): Bytes`](zlib.md#packerend): Gives the end of the stream.
- [`zlib.Unpacker(most: Int? := none)`](zlib.md#unpacker): Unpacks a stream that comes in pieces.
- [`add(data: [Int]): Bytes`](zlib.md#unpackeradd): Takes the next bytes, and gives what they make known.
- [`end()`](zlib.md#unpackerend): Says that nothing more comes.

## std/deflate

Making bytes smaller without a sum behind them (RFC 1951), as zip files and WebSockets have it. [More](deflate.md)

- [`deflate.pack(data: [Int], level: Int := 6): Bytes`](deflate.md#pack): The bytes made smaller.
- [`deflate.unpack(data: [Int], most: Int? := none): Bytes`](deflate.md#unpack): The bytes that were packed.
- [`deflate.unpack_at(data: [Int], at: Int := 0, most: Int? := none): List`](deflate.md#unpack_at): The stream that begins at data[at], whatever follows it, as `[bytes, the place behind it]`.
- [`deflate.Packer(level: Int := 6, reach: Int := 32768)`](deflate.md#packer): Makes bytes smaller that come in pieces.
- [`add(data: [Int]): Bytes`](deflate.md#packeradd): Takes the next bytes, and gives what is ready, which often is nothing.
- [`flush(): Bytes`](deflate.md#packerflush): Gives all that is needed to unpack what was added so far.
- [`end(): Bytes`](deflate.md#packerend): Gives the end of the stream.
- [`forget()`](deflate.md#packerforget): Forgets what was added: what comes from now on copies nothing from before, so that it can be unpacked without that.
- [`deflate.Unpacker(most: Int? := none)`](deflate.md#unpacker): Unpacks a stream that comes in pieces.
- [`add(data: [Int]): Bytes`](deflate.md#unpackeradd): Takes the next bytes, and gives all that they make known.
- [`end()`](deflate.md#unpackerend): Says that nothing more comes.
- [`again(): Bytes`](deflate.md#unpackeragain): Goes on behind the end of a stream, with one that may copy from it, and gives what is in `rest`.
- [`allow(most: Int?)`](deflate.md#unpackerallow): Allows `most` more bytes from now on, whatever came out before.

## std/fetch

Asking web servers for something, and sending them something (HTTP and HTTPS). [More](fetch.md)

- [`fetch.Answer(head, what, address, most, announced, next, end)`](fetch.md#answer): What a server has answered.
- [`read(most: Int := 65536): Bytes`](fetch.md#answerread): The next bytes, as soon as there are any and at most so many, and none at the end.
- [`bytes(): Bytes`](fetch.md#answerbytes): The body: all of it, or what `read` has left.
- [`text(): String`](fetch.md#answertext): The body as text, by the charset in the header content-type: UTF-8, or Latin-1 with the signs that Windows added.
- [`json()`](fetch.md#answerjson): The value that the body has as JSON.
- [`close()`](fetch.md#answerclose): Lets go of the connection.
- [`fetch.Client(options := {})`](fetch.md#client): A client with settings, cookies and connections of its own.
- [`get(address: String, options: Dict := {}): Answer`](fetch.md#clientget): Asks for what is at an address.
- [`request(method: String, address: String, options: Dict := {}): Answer`](fetch.md#clientrequest): Asks with any method, and gives the whole answer.
- [`save(address: String, path: String, options: Dict := {}): Answer`](fetch.md#clientsave): Saves what is at an address as a file, as the proc `save` does.
- [`open(method: String, address: String, options: Dict := {}): Answer`](fetch.md#clientopen): Gives the answer before its body, as the proc `open` does.
- [`close()`](fetch.md#clientclose): Closes the connections that wait.
- [`fetch.get(address: String, options: Dict := {}): Answer`](fetch.md#get): Asks for what is at an address, and gives the whole answer.
- [`fetch.head(address: String, options: Dict := {}): Answer`](fetch.md#head): Asks for the first lines of an answer only: whether something is there, how large, how old.
- [`fetch.post(address: String, options: Dict := {}): Answer`](fetch.md#post): Sends something to an address: `json`, `form` or `body` among the options.
- [`fetch.put(address: String, options: Dict := {}): Answer`](fetch.md#put): As `post`, with the method PUT: what is sent takes the place of what is there.
- [`fetch.patch(address: String, options: Dict := {}): Answer`](fetch.md#patch): As `post`, with the method PATCH: what is sent changes a part of what is there.
- [`fetch.delete(address: String, options: Dict := {}): Answer`](fetch.md#delete): Asks the server to remove what is at an address.
- [`fetch.request(method: String, address: String, options: Dict := {}): Answer`](fetch.md#request): Asks with any method, such as `"OPTIONS"`, and gives the whole answer.
- [`fetch.open(method: String, address: String, options: Dict := {}): Answer`](fetch.md#open): Gives the answer as soon as its first lines are there, for what is too large for the memory or never ends.
- [`fetch.save(address: String, path: String, options: Dict := {}): Answer`](fetch.md#save): Saves what is at an address as a file.

## std/http

A web server: pages, files and services for other programs. [More](http.md)

- [`http.text(status: Int, body: String): Dict`](http.md#text): Plain text.
- [`http.html(status: Int, body: String): Dict`](http.md#html): A page.
- [`http.json(status: Int, value): Dict`](http.md#json): Any value, as JSON.
- [`http.bytes(status: Int, content_type: String, body: [Int]): Dict`](http.md#bytes): Bytes, with a content type: a picture that was made here, say.
- [`http.empty(status: Int): Dict`](http.md#empty): An answer without a body, such as 204.
- [`http.response(status: Int, headers: Dict, body: String | [Int]): Dict`](http.md#response): Just what you say.
- [`http.redirect(status: Int, location: String): Dict`](http.md#redirect): "It is over there." 303 is for after a form, 302 for now, and 301 and 308 for ever: browsers remember those.
- [`http.error_page(status: Int, detail: String := ""): Dict`](http.md#error_page): The small page that the server itself sends for an error.
- [`http.send_file(req: Dict, path: String, options: Dict := {}): Dict`](http.md#send_file): A file from the disk, with all that `app.files` does for one: its type, 304, parts of it.
- [`http.pending(): Dict`](http.md#pending): "The answer comes later." Keep the request, and give the answer to `app.respond`.
- [`http.stream(status: Int, headers: Dict := {}): Dict`](http.md#stream): An answer in pieces: the head goes out now, `app.send` sends a piece, and `app.finish` ends it.
- [`http.header(req: Dict, name: String): String`](http.md#header): A header by its name in any case, or `""` when it was not sent.
- [`http.body_text(req: Dict): String`](http.md#body_text): The body as text.
- [`http.body_json(req: Dict)`](http.md#body_json): The value that was sent as JSON.
- [`http.form(req: Dict): {String}`](http.md#form): The fields of a form that a page has sent with POST.
- [`http.form_all(req: Dict): {[String]}`](http.md#form_all): The same with all the values of each field, for boxes to tick and lists to choose several from.
- [`http.files(req: Dict): [Dict]`](http.md#files): The files that a page has sent in a form with `enctype="multipart/form-data"`, each as `{field, name, type, body}`: the field of the form, the name that the file has there, what it is said to be, and its bytes.
- [`http.cookies(req: Dict): {String}`](http.md#cookies): The cookies that came with the request.
- [`http.set_cookie(res: Dict, name: String, value: String, options: Dict := {}): Dict`](http.md#set_cookie): Gives a cookie along with an answer, and gives the answer back.
- [`http.get(d, key: String := "", other := none)`](http.md#get): `d[key]`, or `other` when there is no such key: for `req.query` and forms.
- [`http.html_escape(s: String): String`](http.md#html_escape): Text so that it means nothing in HTML, also between quotes of either kind.
- [`http.url_decode(s: String, plus: Bool := false): String`](http.md#url_decode): `%20` and the like back into what they stand for.
- [`http.url_encode_path(s: String): String`](http.md#url_encode_path): A path so that it can stand in an address.
- [`http.parse_query(s: String): {String}`](http.md#parse_query): What stands behind the `?` of an address, as a dict.
- [`http.parse_query_all(s: String): {[String]}`](http.md#parse_query_all): The same with all the values of each name.
- [`http.http_date(ms: Int): String`](http.md#http_date): A time as headers have it, from milliseconds since 1970.
- [`http.parse_http_date(s: String): Int`](http.md#parse_http_date): The other way, in seconds since 1970; -1 when it is no such date.
- [`http.reason(status: Int): String`](http.md#reason): What a status is called.
- [`http.server(options: Dict := {}): Server`](http.md#server): A server, which does nothing until `listen()`.
- [`http.Server(loop_)`](http.md#server-1): What `server` gives.
- [`get(pattern: String, handler: Proc): Bool`](http.md#serverget): Answers GET, and HEAD, for the paths of a pattern.
- [`post(pattern: String, handler: Proc): Bool`](http.md#serverpost): Answers POST, as `get` does GET.
- [`put(pattern: String, handler: Proc): Bool`](http.md#serverput): Answers PUT, as `get` does GET.
- [`patch(pattern: String, handler: Proc): Bool`](http.md#serverpatch): Answers PATCH, as `get` does GET.
- [`delete(pattern: String, handler: Proc): Bool`](http.md#serverdelete): Answers DELETE, as `get` does GET.
- [`any(pattern: String, handler: Proc): Bool`](http.md#serverany): Answers all methods, as `get` does GET.
- [`route(method: String, pattern: String, handler: Proc): Bool`](http.md#serverroute): Answers a method by its name, as `get` does GET.
- [`files(prefix: String, folder: String, options: Dict := {}): Bool`](http.md#serverfiles): The files of a folder, below a path.
- [`before(hook: Proc): Bool`](http.md#serverbefore): Runs before the routes, `proc(req)`.
- [`after(hook: Proc): Bool`](http.md#serverafter): Sees every answer on its way out, `proc(req, res)`, and may give another one.
- [`not_found(handler: Proc): Bool`](http.md#servernot_found): Answers for paths that no route has.
- [`on_error(handler: Proc): Bool`](http.md#serveron_error): Is told when a handler fails, `proc(req, err)`, and may give the answer.
- [`listen(): Bool`](http.md#serverlisten): Serves until the server is stopped: by `stop`, by Ctrl-C or by SIGTERM.
- [`start(): Bool`](http.md#serverstart): For programs that do something else as well: `start()` begins to listen, and each `poll(ms)` serves for up to so long.
- [`poll(ms: Int): Bool`](http.md#serverpoll): Serves for up to `ms`, see `start`.
- [`stop(within_ms: Int? := none): Bool`](http.md#serverstop): Ends the server in good order: nobody new comes in, connections without a request are closed, and requests that have come in by now have `within_ms` (the option `shutdown_timeout_ms`) to be answered.
- [`running(): Bool`](http.md#serverrunning): Is it running?
- [`port(): Int`](http.md#serverport): The port, which is the real one after `start()` also with the option `port: 0`.
- [`respond(req: Dict, res: Dict): Bool`](http.md#serverrespond): The answer to a request whose handler has returned `pending()`.
- [`send(req: Dict, data: String | [Int]): Bool`](http.md#serversend): One more piece of a `stream`: a text or a byte list.
- [`finish(req: Dict): Bool`](http.md#serverfinish): The end of a `stream`.
- [`backlog(req: Dict): Int`](http.md#serverbacklog): How many bytes the client has not taken yet.
- [`timer(ms: Int, work: Proc): Int`](http.md#servertimer): Calls `work()` once, in `ms`.
- [`every(ms: Int, work: Proc): Int`](http.md#serverevery): Calls `work()` every `ms`.
- [`cancel(id: Int): Bool`](http.md#servercancel): Ends a timer.
- [`stats(): Dict`](http.md#serverstats): `{connections, accepted, refused, requests, draining}`.
- [`options(): Dict`](http.md#serveroptions): The options in use.

## std/websocket

Connections over which both sides send messages at any time, as web pages have them (WebSockets, RFC 6455). [More](websocket.md)

- [`websocket.Engine(is_client: Bool, options: Dict := {})`](websocket.md#engine): The protocol alone, without a connection: it takes the bytes that came and gives the bytes to send.
- [`websocket.Socket(c, engine: engines.Engine, options: Dict, name: String, place: String, early: Bytes)`](websocket.md#socket): A WebSocket that is open.
- [`receive(ms: Int? := none)`](websocket.md#socketreceive): The next message: a String or Bytes, or `none` when the other side has closed; `code` and `reason` then say why.
- [`send(message: String | List | Proc)`](websocket.md#socketsend): Sends a message: a String as a text, a list of numbers as bytes.
- [`ping()`](websocket.md#socketping): Asks the other side whether it is there.
- [`close(code: Int := 1000, reason: String := "")`](websocket.md#socketclose): Ends it.
- [`websocket.connect(address: String, options: Dict := {}): Socket`](websocket.md#connect): Opens a WebSocket at an address that begins with ws:// or wss://, which is the one over TLS.
- [`websocket.handshake(request: Dict, options: Dict := {}): Dict`](websocket.md#handshake): Says whether a request may become a WebSocket, and what to answer: the server's side of the beginning without a connection, for servers that read requests themselves.
- [`websocket.accept(c, request: Dict? := none, options: Dict := {}): Socket`](websocket.md#accept): The server's side: makes a WebSocket of a connection that came.

## std/mail

Mails, written and read (RFC 5322 and MIME). [More](mail.md)

- [`mail.stringify(mail: Dict, options := {}): String`](mail.md#stringify): A mail as it travels: ASCII only, with lines that end in CR LF.
- [`mail.recipients(mail: Dict): [String]`](mail.md#recipients): The addresses of all who get a mail, from `to`, `cc` and `bcc`, each once.
- [`mail.parse(b: List | String): Dict`](mail.md#parse): What is in a mail: the fields above.
- [`mail.tree(b: List | String): Part`](mail.md#tree): A mail as it is built, for programs to which `parse` does not tell enough: the outermost part, with the others in it.
- [`mail.Part(p: Dict)`](mail.md#part): One part of a mail: a text, a file, or a box with other parts.
- [`header(name: String): String`](mail.md#partheader): The first header of this name in plain letters, or `""`.
- [`bytes(): Bytes`](mail.md#partbytes): What is in it, unpacked.
- [`text(): String`](mail.md#parttext): The same as a text, by the character set that the mail names.
- [`mail.address(text: String): Dict`](mail.md#address): One person that a program or a user has written, as `{name, address}`.
- [`mail.is_address(text: String): Bool`](mail.md#is_address): Is this an address, without a name, to which a mail can go?
- [`mail.addresses(text: String): [Dict]`](mail.md#addresses): The people of a list as mails have it, with commas between them.

## std/smtp

Sends mails that `std/mail` writes (SMTP: RFC 5321, 6409, 8314). [More](smtp.md)

- [`smtp.send(host: String, mail: Dict, options: Dict := {}): Dict`](smtp.md#send): Sends one mail and closes the connection again.
- [`smtp.connect(host: String, options: Dict := {}): Session`](smtp.md#connect): A connection to a server that is ready for mails: encrypted, and with the password said.
- [`smtp.start(connection, host: String, options: Dict := {}): Session`](smtp.md#start): The same on a connection that is there already: one that goes through something else, or one of a test.
- [`smtp.Session(connection, host: String, options: Dict)`](smtp.md#session): A connection to a server for mails.
- [`send(mail: Dict, options: Dict := {}): Dict`](smtp.md#sessionsend): Hands over a mail, a dict as `std/mail` has it, to all in `to`, `cc` and `bcc`.
- [`send_bytes(from: String, to: [String], data: List | String, options: Dict := {}): Dict`](smtp.md#sessionsend_bytes): The same for a mail that is written already: one that is sent on, or that another program has signed.
- [`close()`](smtp.md#sessionclose): Says good-bye.

## std/tls

Connections that nobody on the way can read or change (TLS 1.3 and 1.2). [More](tls.md)

- [`tls.Connection(bottom, engine, host: String)`](tls.md#connection): A connection with TLS on top of another one.
- [`read(most: Int := 65536): Bytes`](tls.md#connectionread): The bytes that have come, as soon as there are any, and at most so many.
- [`write(data: String | List)`](tls.md#connectionwrite): Sends all of a text or of bytes.
- [`finish()`](tls.md#connectionfinish): Says that nothing more will be written.
- [`waiting(ms: Int := 0): Bool`](tls.md#connectionwaiting): Whether `read` has an answer without waiting: something has come, or the end.
- [`close()`](tls.md#connectionclose): Ends it, and the connection below as well.
- [`tls.client(host: String, options: Dict := {}): clients.Client`](tls.md#client): The engine of a client for the server `host`, with the options of `connect`, for programs that move the bytes themselves.
- [`tls.start(c, host: String, options: Dict := {}): Connection`](tls.md#start): TLS on top of a connection that is there already, with the options of `connect`.
- [`tls.connect(host: String, port: Int, options: Dict := {}): Connection`](tls.md#connect): A connection to a port of a host, once it is secure.
- [`tls.Server(options: Dict)`](tls.md#server): What a server needs for all its connections, with the files read.
- [`engine(): servers.Server`](tls.md#serverengine): The engine for one client, for programs that move the bytes themselves.
- [`start(c): Connection`](tls.md#serverstart): The secure connection to a client that came.
- [`tls.server(options: Dict): Server`](tls.md#server-1): The settings of a server.
- [`tls.self_signed(names: [String] := ["localhost", "127.0.0.1", "::1"], days: Int := 365): Dict`](tls.md#self_signed): A certificate for these names and addresses, and its key, to try things out with.

## std/net

Connections to other programs, on this computer and on others (TCP). [More](net.md)

- [`net.Connection(handle, host, port, options)`](net.md#connection): A connection.
- [`read(most: Int := 65536): Bytes`](net.md#connectionread): The bytes that have come, as soon as there are any, and at most so many.
- [`write(data: String | List)`](net.md#connectionwrite): Sends all of a text or of bytes.
- [`finish()`](net.md#connectionfinish): Says that nothing more will be written: the other side reads the end.
- [`waiting(ms: Int := 0): Bool`](net.md#connectionwaiting): Whether `read` has an answer without waiting: something has come, or the end.
- [`close()`](net.md#connectionclose): Ends it for both directions.
- [`net.connect(host: String, port: Int, options: Dict := {}): Connection`](net.md#connect): A connection to a port of a host.
- [`net.Listener(handle, host, port, options)`](net.md#listener): Waits for connections at a port.
- [`accept(ms: Int? := none): Connection`](net.md#listeneraccept): The next connection.
- [`close()`](net.md#listenerclose): Ends it.
- [`net.listen(port: Int, options: Dict := {}): Listener`](net.md#listen): Waits for connections at a port.
- [`net.pair(): [Connection]`](net.md#pair): Two connections, `[a, b]`: what is written to one is read from the other.

## std/url

Addresses of the web, taken apart and put together. [More](url.md)

- [`url.encode_component(s: String): String`](url.md#encode_component): A text as it can stand in any part of an address: all but letters, digits and `-._~` becomes `%` and two digits for each byte.
- [`url.decode_component(s: String): String`](url.md#decode_component): The way back.
- [`url.parse_query_pairs(qs: String): [[String]]`](url.md#parse_query_pairs): What stands behind the `?` of an address, as pairs of a name and a value.
- [`url.parse_query(qs: String): {String}`](url.md#parse_query): The same as a dict.
- [`url.build_query(params: Dict | List): String`](url.md#build_query): The way back, from a dict or from pairs.
- [`url.parse(raw_url: String): Dict`](url.md#parse): An address taken apart: `{scheme, userinfo, host, port, path, query, fragment}`.
- [`url.format(parts: Dict): String`](url.md#format): An address out of its parts.
- [`url.join(base: String, reference: String): String`](url.md#join): What `reference` means on a page at the address `base`, as a link there or in the answer of a server: RFC 3986, section 5.2.

## std/sqlite

Databases in one file each, with the SQLite of the system. [More](sqlite.md)

- [`sqlite.open(path: String, options: Dict := {}): Database`](sqlite.md#open): Open a database: a file, or ":memory:" for one that is gone when it is closed.
- [`sqlite.version(library: String? := none): String`](sqlite.md#version): The version of SQLite, such as "3.45.1".
- [`sqlite.quote_name(name: String): String`](sqlite.md#quote_name): A name of a table, a column or an index as SQL writes it, whatever is in it.
- [`sqlite.Database(path: String, options: Dict := {})`](sqlite.md#database): An open database. open() makes one.
- [`query(sql: String, values: List | Dict := []): [Dict]`](sqlite.md#databasequery): All rows of a SELECT, each a dict with the names of the columns as its keys, in their order.
- [`rows(sql: String, values: List | Dict := []): [List]`](sqlite.md#databaserows): As query(), but each row is a list with the values in the order of the columns.
- [`one(sql: String, values: List | Dict := []): Dict?`](sqlite.md#databaseone): The first row, or none when there is none.
- [`value(sql: String, values: List | Dict := [])`](sqlite.md#databasevalue): The first column of the first row, or none when there is no row.
- [`each(sql: String, values: List | Dict, work: Proc | Dict)`](sqlite.md#databaseeach): Call `work` with one row after the other, each a dict as from query().
- [`run(sql: String, values: List | Dict := []): Int`](sqlite.md#databaserun): Run a statement, and return how many rows an INSERT, UPDATE or DELETE has changed.
- [`script(sql: String)`](sqlite.md#databasescript): Run several statements that stand behind each other, with ; between them.
- [`transaction(work: Proc | Dict, kind: String := "immediate")`](sqlite.md#databasetransaction): Call `work`, and do all that it changes in the database or nothing: an error in it undoes everything, and goes on.
- [`prepare(sql: String): Statement`](sqlite.md#databaseprepare): A statement that is used many times, with other values each time.
- [`last_id(): Int`](sqlite.md#databaselast_id): The number of the row that was added last with this connection: its INTEGER PRIMARY KEY, if the table has one.
- [`changes(): Int`](sqlite.md#databasechanges): How many rows the last INSERT, UPDATE or DELETE has changed: what run() returned, also when it was query() or script() that did it.
- [`tables(): [String]`](sqlite.md#databasetables): The names of the tables, sorted.
- [`quote_name(name: String): String`](sqlite.md#databasequote_name): The same as sqlite.quote_name(), for code that does not know which kind of database it was given.
- [`backup(path: String)`](sqlite.md#databasebackup): Copy the whole database into another file, as it is at this moment, also while other programs use it.
- [`close()`](sqlite.md#databaseclose): Let go of the file.
- [`sqlite.Statement(db: Database, sql: String)`](sqlite.md#statement): A statement that Database.prepare() made ready.
- [`query(values: List | Dict := []): [Dict]`](sqlite.md#statementquery): All rows, each a dict.
- [`rows(values: List | Dict := []): [List]`](sqlite.md#statementrows): All rows, each a list.
- [`one(values: List | Dict := []): Dict?`](sqlite.md#statementone): The first row, or none.
- [`value(values: List | Dict := [])`](sqlite.md#statementvalue): The first column of the first row, or none.
- [`each(values: List | Dict, work: Proc | Dict)`](sqlite.md#statementeach): Call `work` with one row after the other.
- [`run(values: List | Dict := []): Int`](sqlite.md#statementrun): Run it, and return how many rows were changed.
- [`columns(): [String]`](sqlite.md#statementcolumns): The names of the columns that it gives, also when two are the same.
- [`close()`](sqlite.md#statementclose): Let go of it.

## std/ui

Programs with windows: buttons, texts, lists, tables, menus and dialogs. [More](ui.md)

- [`ui.Window(title: String, w: Int := 0, h: Int := 0)`](ui.md#window): A window: its title, and how wide and high it is inside, `ui.Window("Notes", 480, 320)`.
- [`ui.run(windows: List)`](ui.md#run): Show several windows, and come back when the last one is closed.
- [`ui.set(widget, fields: Dict)`](ui.md#set): Set any of a widget's fields, and give the widget back.
- [`ui.Column(kids: List)`](ui.md#column): Widgets below one another.
- [`ui.Row(kids: List)`](ui.md#row): Widgets next to one another, with `gap` and `pad` as in a `Column`.
- [`ui.Flow(kids)`](ui.md#flow): Widgets next to one another that go on below where the room ends, as words do.
- [`ui.Grid(rows: [List])`](ui.md#grid): Rows of widgets that line up: `ui.Grid([[a, b], [c, d]])`.
- [`ui.Box(kid)`](ui.md#box): One widget with room around it (`pad`), and a background if `fill` names a colour of `ui.color`.
- [`ui.Space()`](ui.md#space): Nothing.
- [`ui.Scroll(kid)`](ui.md#scroll): A widget that may be larger than its room: the rest can be scrolled to.
- [`ui.Tabs(pages: [List])`](ui.md#tabs): Pages of which one is shown: `ui.Tabs([["General", widget], ["Sound", other]])`.
- [`ui.TabRow(names: [String], at: Int := 0, fn: Proc? := none)`](ui.md#tabrow): The names of pages alone, for a program that shows the pages itself.
- [`ui.Split(a, b)`](ui.md#split): Two widgets with a border between them that can be moved.
- [`ui.Section(title: String, kid)`](ui.md#section): A title over the widget that belongs to it.
- [`ui.form(widgets: List)`](ui.md#form): Widgets below one another, each with its name to the left.
- [`ui.labelled(widget)`](ui.md#labelled): A widget with its name above it.
- [`ui.Label(text: String)`](ui.md#label): A line of text; `set_text(text)` changes it.
- [`ui.paragraph(says: String)`](ui.md#paragraph): A text that takes as many lines as it needs.
- [`ui.Line()`](ui.md#line): A thin line between things.
- [`ui.Picture(image: List, name: String := "")`](ui.md#picture): A picture, as `load_picture` gives it, and what it is called for somebody who cannot see it.
- [`ui.Progress(name: String, at: Int | Float := 0)`](ui.md#progress): How far something has come: `at` is from 0 to 1, or -1 when nobody knows.
- [`ui.Button(text: String, fn: Proc? := none)`](ui.md#button): A button.
- [`ui.Toggle(text, on := false, fn := none)`](ui.md#toggle): A button that stays down while something is on.
- [`ui.Check(text: String, on: Bool? := false, fn: Proc? := none)`](ui.md#check): Something to tick.
- [`ui.Switch(text: String, on: Bool? := false, fn: Proc? := none)`](ui.md#switch): The same as a `Check`, as a switch.
- [`ui.Radio(name: String, options: [String], at: Int := 0, fn: Proc? := none)`](ui.md#radio): Several things of which one is chosen, all of them to be seen.
- [`ui.Choice(name: String, options: [String], at: Int := 0, fn: Proc? := none)`](ui.md#choice): The same as a `Radio` in little room: the others are seen when it is opened.
- [`ui.Slider(name: String, low: Int | Float, high: Int | Float, at: Int | Float, fn: Proc? := none)`](ui.md#slider): A number from `low` to `high`, chosen by sliding.
- [`ui.Number(name: String, low: Int, high: Int, at: Int, fn: Proc? := none)`](ui.md#number): A whole number from `low` to `high` that can be typed.
- [`ui.Field(name: String, text: String := "", fn: Proc? := none)`](ui.md#field): A line to type into: its name, what stands in it at first, and `fn`, which is given the field whenever it changes.
- [`ui.Area(name: String, text: String := "", fn: Proc? := none)`](ui.md#area): Many lines to type into, otherwise as a `Field`.
- [`ui.List(name, items := [], fn := none)`](ui.md#list): A list of texts of which one can be chosen; with `many` several.
- [`ui.Table(name, columns, rows := [], fn := none)`](ui.md#table): Rows of values below the names of columns, which are made with `column`.
- [`ui.column(title: String, width: Int := 0): Dict`](ui.md#column-1): A column of a `Table`: its name, and how wide it is, 0 for what is left over.
- [`ui.MenuBar(menus: [List])`](ui.md#menubar): The menus at the top of a window: `ui.MenuBar([["File", items], ["Help", items]])`.
- [`ui.item(text: String, key: String := "", fn: Proc? := none): Dict`](ui.md#item): Something in a menu: its text, a key that does the same, such as "Ctrl+S" or "" for none, and what it does.
- [`ui.tick(text: String, on: Bool, fn: Proc): Dict`](ui.md#tick): Something in a menu that is on or off.
- [`ui.more(text: String, items: [Dict] | Proc): Dict`](ui.md#more): A menu in a menu.
- [`ui.line(): Dict`](ui.md#line-1): A line between the items of a menu.
- [`ui.message(win, title: String, says: String, kind: String := "info"): Dict`](ui.md#message): Tell something in a dialog.
- [`ui.confirm(win, title: String, says: String, yes: String, danger: Bool, fn: Proc): Dict`](ui.md#confirm): Ask whether to do something.
- [`ui.prompt(win, title: String, name: String, start: String, yes: String, fn: Proc): Dict`](ui.md#prompt): Ask for a line of text.
- [`ui.dialog(win, title: String, content, buttons: [List], on_cancel: Proc? := none): Dict`](ui.md#dialog): A dialog with any widget in it.
- [`ui.open_file(win, options: Dict, fn: Proc): Dict?`](ui.md#open_file): Ask for a file that is there.
- [`ui.save_file(win, options: Dict, fn: Proc): Dict?`](ui.md#save_file): Ask where to save a file.
- [`ui.choose_folder(win, options: Dict, fn: Proc)`](ui.md#choose_folder): Ask for a folder.
- [`ui.choose_color(win, place: List, now: Int, none_text: String, fn: Proc)`](ui.md#choose_color): Ask for a colour, a number such as 0xd9302c.
- [`ui.load_picture(path: String): List`](ui.md#load_picture): Read a picture from a PNG, JPEG, GIF or WebP file, for `Picture` and `icon_of`.
- [`ui.icon_of(picture: List): Dict`](ui.md#icon_of): A picture for wherever the name of an icon can stand.
- [`ui.Widget()`](ui.md#widget): What every widget is.
- [`ui.Drawing(w: Int, h: Int, draw: Proc, name: String := "")`](ui.md#drawing): Room to draw in, `w` wide and `h` high: `draw` is given its place in the window, x, y, w and h, and paints there with `ui.canvas`.
- [`ui.canvas`](ui.md#canvas): What draws: `fill(x, y, w, h, color)`, `frame(x, y, w, h, thick, color)`, `polygon(points, color)`, `gradient(...)` and more.
- [`ui.write(text: String, x: Int, y: Int, kind: String := "body", color: Int? := none): Int`](ui.md#write): Write a line of text while drawing, with its upper left corner at x and y, and give the x behind its end.
- [`ui.text_size(text: String, kind: String := "body"): [Int]`](ui.md#text_size): How wide and how high a line of text is: `[w, h]`.
- [`ui.color`](ui.md#color): The colours of the theme by their names: `window`, `text`, `muted`, `line`, `accent`.
- [`ui.px(n)`](ui.md#px): How many pixels `n` is on this screen.
- [`ui.apply(scale: Int | Float, theme: String): Bool`](ui.md#apply): Make everything larger or smaller (1 is the usual size) and choose the colours: "light", "dark", "strong-light" or "strong-dark".
- [`ui.use_wishes(): Bool`](ui.md#use_wishes): The scale and the theme from the environment, once more.
- [`ui.save_picture(win, path: String)`](ui.md#save_picture): Save what a window shows as a picture.

## std/tasks

Do several things at once: answer many connections, wait for several programs, stop what takes too long. [More](tasks.md)

- [`tasks.Task(work, scope, group)`](tasks.md#task): What `start` gives: a task that runs or has ended.
- [`result()`](tasks.md#taskresult): What its proc has returned.
- [`cancel()`](tasks.md#taskcancel): Tells it to end: a CancelledError is raised where it waits.
- [`tasks.Group(owner)`](tasks.md#group): What `group` hands to its proc, to start tasks with.
- [`start(work: Proc | Dict): Dict`](tasks.md#groupstart): A new task that does `work()`.
- [`cancel()`](tasks.md#groupcancel): Ends all its tasks, and its proc where that waits the next time.
- [`tasks.group(work: Proc | Dict)`](tasks.md#group-1): Does `work(g)`, which starts tasks with `g.start`, and returns what that returns, once all the tasks have ended.
- [`tasks.within(ms: Int, work: Proc | Dict)`](tasks.md#within): Does `work()` and returns what that returns, if it takes at most so many milliseconds.
- [`tasks.shielded(ms: Int, work: Proc | Dict)`](tasks.md#shielded): The same for what still has to be done after the task was cancelled, such as telling the other side: `work()` can wait once more, for so many milliseconds.
- [`tasks.pause()`](tasks.md#pause): Lets the others go on that can.
- [`tasks.current()`](tasks.md#current): The task that runs, or `none` outside of tasks.
- [`tasks.with_value(key: String, value, work: Proc | Dict)`](tasks.md#with_value): Does `work()` and returns what that returns.
- [`tasks.value_of(key: String, otherwise := none)`](tasks.md#value_of): What the nearest `with_value` around here has said for this key, or `otherwise`.
- [`tasks.until_interrupted()`](tasks.md#until_interrupted): Waits until somebody wants the program to end: with Ctrl-C, or the system.
- [`tasks.map(items: List, work: Proc | Dict, most: Int := 100): List`](tasks.md#map): Does `work(item)` for all of them, at most so many at a time, and returns the results in the order of the items.
- [`tasks.first(works: List)`](tasks.md#first): Does all of these at once and returns what the first to end returns; the others are cancelled.
- [`tasks.serve(listener: Int, handler: Proc | Dict, options: Dict := {})`](tasks.md#serve): Accepts connections and does `handler(connection)` in a task for each, for ever; closes the connection when that has ended.
- [`tasks.Channel(room: Int := 0)`](tasks.md#channel): Hands values from one task to another.
- [`send(value)`](tasks.md#channelsend): Puts a value in, and waits while there is no room.
- [`more(): Bool`](tasks.md#channelmore): Is there a value, now or later?
- [`receive()`](tasks.md#channelreceive): The oldest value; waits until there is one.
- [`close()`](tasks.md#channelclose): Nothing more will be sent.
- [`tasks.Lock(most: Int := 1)`](tasks.md#lock): For what only one task may do at a time, or only so many: `l.hold(work)` does `work()` when it is its turn, and lets the next one in when that has ended, also with an error.
- [`hold(work: Proc | Dict)`](tasks.md#lockhold): Does `work()` when it is its turn, and returns what that returns.
- [`take()`](tasks.md#locktake): Waits for its turn, and keeps the others out until somebody calls `give()`.
- [`give()`](tasks.md#lockgive): Lets the next one in.

## std/workers

Spread work over the processors of the machine. [More](workers.md)

- [`workers.count(): Int`](workers.md#count): How many processors this program may use.
- [`workers.map(items: List | Proc | Dict, work: Proc | Dict | List): List`](workers.md#map): What `work` makes of each item, in their order.
- [`workers.map_with(items: List | Proc | Dict, work: Proc | Dict | List, options: Dict): List`](workers.md#map_with): The same with options: `workers`, how many copies, at most one for each item, and `classes`, those of the objects in the results.
- [`workers.crew(work: Proc | Dict, copies: Int? := none, classes: List := []): Dict`](workers.md#crew): Copies of this program that stay and wait for work: one for each processor, or `copies` of them.
- [`workers.Crew(work: Proc | Dict, copies: Int? := none, classes: List := [])`](workers.md#crew-1): What `crew` gives.
- [`ask(item)`](workers.md#crewask): What `work(item)` returns, done by one of the copies; waits until one is free.
- [`map(items: List): List`](workers.md#crewmap): What `work` makes of each item, in their order.
- [`close()`](workers.md#crewclose): The copies end; those that work do so when they are ready.
- [`workers.listen(host: String, port: Int): Int`](workers.md#listen): The listening socket for this address, as `tcp_listen(host, port)` gives it.
- [`workers.copies(work: Proc | Dict, n: Int? := none, options: Dict := {})`](workers.md#copies): Does `work(i)` in several copies of this program at once, with 0, 1, 2 and so on for `i`: one for each processor, or `n` of them.
- [`workers.leaving(): Bool`](workers.md#leaving): Is this a copy that is to take no more work, since the program is to end or a later version does the work?

## std/ffi

Calling libraries that are written in C, and the memory they work with. [More](ffi.md)

- [`ffi.sizeof(kind: String): Int`](ffi.md#sizeof): How many bytes a value of a kind takes.
- [`ffi.alignof(kind: String): Int`](ffi.md#alignof): Of how many bytes the address of such a value has to be a multiple.
- [`ffi.sig_arity(sig: String): Int`](ffi.md#sig_arity): How many values a function takes that has this signature.
- [`ffi.Library(path)`](ffi.md#library): A library that is loaded: what `ffi.open` and `ffi.libc` give.
- [`sym(name)`](ffi.md#librarysym): The address of a function or a variable of the library.
- [`call(name, sig, args)`](ffi.md#librarycall): Call a function once.
- [`bind(name, sig)`](ffi.md#librarybind): A proc that calls a function of the library, with up to six values.
- [`close()`](ffi.md#libraryclose): Let the library go.
- [`ffi.Buffer(size)`](ffi.md#buffer): Memory that C can read and write, at the address `ptr`, of `size` bytes: what `ffi.buffer` and the procs that begin with `from_` give.
- [`read(kind, offset)`](ffi.md#bufferread): The value of a kind that stands `offset` bytes behind the beginning.
- [`write(kind, offset, val)`](ffi.md#bufferwrite): Put a value of a kind there.
- [`bytes()`](ffi.md#bufferbytes): All of it, as bytes of OMG.
- [`cstr()`](ffi.md#buffercstr): The text at its beginning, up to the first zero byte.
- [`wstr()`](ffi.md#bufferwstr): The text at its beginning when it is one of Windows, with two bytes for a character.
- [`free()`](ffi.md#bufferfree): Give the memory back.
- [`ffi.StructInstance(layout, ptr, owned)`](ffi.md#structinstance): A `struct` in memory, at the address `ptr`: what calling a `Struct` gives, and its `wrap`.
- [`get(field)`](ffi.md#structinstanceget): What is in a field: a list where the field is an array, and bytes for one of `u8`.
- [`set(field, val)`](ffi.md#structinstanceset): Put a value into a field.
- [`to_dict()`](ffi.md#structinstanceto_dict): All fields as a dict.
- [`free()`](ffi.md#structinstancefree): Give the memory back, if it was made for this and not given by C.
- [`ffi.Struct(fields)`](ffi.md#struct): How a `struct` of C lies in memory, with the gaps that a C compiler leaves: what `ffi.struct_def` gives.
- [`offset_of(name)`](ffi.md#structoffset_of): How many bytes a field is behind the beginning.
- [`allocate()`](ffi.md#structallocate): One in new memory, filled with zeros.
- [`new()`](ffi.md#structnew): The same as `allocate`.
- [`wrap(ptr)`](ffi.md#structwrap): One that is in memory already, at an address that C gave.
- [`ffi.Callback(sig, fn)`](ffi.md#callback): A proc that C can call, at the address `ptr`: what `ffi.callback` gives.
- [`free()`](ffi.md#callbackfree): C may not call it any more.
- [`ffi.open(path: String): Library`](ffi.md#open): Load a library: a name that the system finds, or a path.
- [`ffi.buffer(size: Int): Buffer`](ffi.md#buffer-1): Memory of so many bytes, all zero.
- [`ffi.from_bytes(b: List): Buffer`](ffi.md#from_bytes): Memory with these bytes in it.
- [`ffi.from_cstr(s: String): Buffer`](ffi.md#from_cstr): Memory with a text in it as C has them, with a zero byte at its end.
- [`ffi.from_wstr(s: String): Buffer`](ffi.md#from_wstr): Memory with a text in it as functions of Windows want them whose names end with `W`.
- [`ffi.struct_def(fields: List): Struct`](ffi.md#struct_def): A `struct`, from a list of its fields in their order: `[name, kind]`, or `[name, kind, count]` for an array.
- [`ffi.callback(sig: String, fn: Proc | Dict): Callback`](ffi.md#callback-1): A proc for a function that wants the address of one.
- [`ffi.is_windows(): Bool`](ffi.md#is_windows): Is this Windows?
- [`ffi.libc(): Library`](ffi.md#libc): The C library of the system: `msvcrt.dll` on Windows, and what every program is linked with elsewhere.
