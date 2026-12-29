# Programs of earlier versions

What [ADR 83](../../docs/adr/0083-what-stays.md) promises, tried: `X.Y.Z.tar.gz` holds the
conformance programs of a released version as they were, with what they had to print. `tests/run.sh kept` runs
them with the toolchain of today.

`X.Y.Z.txt` names those that do something else now, each with the reason. Whoever breaks one has two ways:
repair the change, or add the line here and the same to the changelog, under *Can break a program*. A line for a
program that still does the same is a mistake too, so the list stays true.

With each release:

```sh
git archive --format=tar vX.Y.Z tests/conformance | gzip -9n > tests/kept/X.Y.Z.tar.gz
echo '# Programs of X.Y.Z that do something else now, with the reason.' > tests/kept/X.Y.Z.txt
```

The programs stay in their archives, so that nothing else in the repository looks at old programs, and
nobody repairs one.
