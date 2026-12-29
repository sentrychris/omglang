# @TITLE@

This is a list of packages for the programming language
[OMG](https://github.com/sentrychris/omglang), kept with `omg-pkg`.
Look through it at <@SITE@/>.

## Using a package

Tell `omg-pkg` once about this list:

    omg-pkg source add @NAME@ @SITE@ --key @KEY@

Then, in a project:

    omg-pkg search shapes
    omg-pkg add shapes

Nothing that belongs to a package runs while it is fetched, and
`omg-pkg` says what its code can do: read files, use the network, start
programs.

## Putting a package here

1. Your package is in a Git repository that everybody can read over
   `https://`, on GitHub or anywhere else.
2. In its directory say `omg-pkg publish`. It looks whether all is well,
   makes a key for you the first time, and then shows an address.
3. Open that address and press the button there. You need an account on
   GitHub for that. It sends one small file, which says which commit of
   your repository this version is, and has your signature.

A check looks at it within minutes, and its report tells what is wrong, if
anything is. After that a person looks at new packages, and accepts them.

What is asked of a package:

- **The name is honest.** It is not almost like that of another package or
  of a module that comes with OMG. Nobody keeps names for later: there has
  to be something in the package.
- **It says what it is**: a description, a license, and the repository.
- **It does what it says.** Code that does something behind the back of
  whoever uses it is taken off the list, with everything else by the same
  author.
- What it needs is in this list, too. It is smaller than 8 MB.

A version stays what it is, for good: there is no way to change or delete
one. If something is wrong with it, publish a new one, and say
`omg-pkg withdraw NAME VERSION "why"`. Nobody gets it any more then who
does not have it already.

**You have lost your key, or somebody else goes on with your package?**
Open an issue. The keepers will want to see that it is you, for instance
with a commit in the repository that the package has always come from.

**You have found something bad in a package?** Open an issue with its name
and version. If it should not be seen by everybody yet, use "Report a
vulnerability" under "Security".

## For the keepers

The guide is
[docs/14-keeping-a-list.md](https://github.com/sentrychris/omglang/blob/main/docs/14-keeping-a-list.md).
In short: read the report of the check. Accept nothing that it finds
faults in, and nothing that changes other files than those in `releases/`
unless a keeper has sent it. The rest is done by a machine.
