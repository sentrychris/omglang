# What the tests of std/yaml read

- `cases.json`: the 402 cases of the public collection *yaml-test-suite* of the YAML project, a line for each: the text, and what has to come
  out (`docs`, the value of each document) or that it is wrong (`fail`). They were taken from the package `yaml-test-suite` 0.2.1 of npm.
  29 of them have no expected value there, because JSON has no way to write it: a list as a key, a key that is empty. Those are marked
  `own`, and what stands there was looked at by hand: 16 of them are refused by std/yaml, since a list or a dict cannot be a key, or because a key is there twice.
- `values.py` makes random values, `written.omg` writes them as YAML and reads them again, and `values.py --check` reads them with PyYAML, twice: with its own
  reader and with libyaml. Both read YAML 1.1.

The package says:

> MIT License
>
> Copyright (c) fisker Cheung <lionkay@gmail.com> (https://www.fiskercheung.com/)
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"),
> to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense,
> and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
> IN THE SOFTWARE.
