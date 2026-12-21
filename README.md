Mo - Mustache Templates in Bash
===============================

`mo` fills in [Mustache] templates with data from the Bash environment. It is written in pure Bash, runs on Bash 3.2 and newer, and is a single file that you can run as a command or load into your own scripts.

    $ cat demo/fun-trip.mo
    Hello, {{NAME}}.

    I hope your {{TIME_PERIOD}} was fun.

    $ NAME=Tyler TIME_PERIOD=weekend ./mo demo/fun-trip.mo
    Hello, Tyler.

    I hope your weekend was fun.

Sections, loops over arrays, functions, partials and more are described below. The [demo scripts](demo/) have more examples.


Installation
------------

### Download the file

`mo` is one self-contained file. Put it in a folder in your `PATH`, such as `~/.local/bin/` or `/usr/local/bin/`.

    curl -sSL https://raw.githubusercontent.com/tests-always-included/mo/master/mo -o mo
    chmod +x mo
    mv mo ~/.local/bin/
    echo "works" | mo

To pin a release, use the tag instead of `master`, such as `.../mo/4.1.0/mo`. The same file can be copied into a project and sourced; see [Using mo in a script](#using-mo-in-a-script).


### bpm

[bpm](https://github.com/bpm-rocks/bpm) 2.x installs the `mo` command into `bpm-modules/.bin/` and lets scripts load the `mo` function.

    bpm install mo

    # In a script
    . bpm
    bpm::include mo
    echo "Hi {{NAME}}" | NAME=you mo

`bpm::include mo` loads `libmo`, which only defines functions and variables. `bpm bundle` can build `mo` into your own single-file script: list `mo` in your `bpm.ini` `[dependencies]` and keep the `bpm::include mo` line.


### bpkg

[bpkg](https://github.com/bpkg/bpkg) installs `mo` into `deps/bin/` for a project, or with `-g` into `~/.local/bin/` (`/usr/local/bin/` for root).

    bpkg install tests-always-included/mo
    bpkg install -g tests-always-included/mo


### Docker

Images are published to the GitHub Container Registry for each release. Templates come from stdin or from files you mount; variables come from `-e`.

    echo 'Hi {{NAME}}' | docker run --rm -i -e NAME=you ghcr.io/tests-always-included/mo:4.1.0
    docker run --rm -v "$PWD:/data" -e NAME=you ghcr.io/tests-always-included/mo:4.1.0 /data/template


Command line
------------

    mo [OPTIONS] [FILE ...]

Each FILE is rendered in turn and written to stdout. Without files, the template is read from stdin.

| Option | Description |
|--------|-------------|
| `--allow-function-arguments` | Pass the arguments in a tag to the function as `$1`, `$2` and so on. Same as `MO_ALLOW_FUNCTION_ARGUMENTS`. |
| `-d`<br>`--debug` | Write debug information to stderr. Same as `MO_DEBUG`. |
| `-u`<br>`--fail-not-set` | Fail when a variable is not set, instead of using an empty string. Same as `MO_FAIL_ON_UNSET`. |
| `-x`<br>`--fail-on-function` | Fail when a function returns a non-zero status. Same as `MO_FAIL_ON_FUNCTION`. |
| `-f`<br>`-p`<br>`--fail-on-file` | Fail when a file or partial does not exist. Same as `MO_FAIL_ON_FILE`. |
| `-e`<br>`--false` | Treat the string "false" as empty in sections. Same as `MO_FALSE_IS_EMPTY`. |
| `-s=FILE`<br>`--source=FILE` | Source FILE (a Bash script with variable assignments) before rendering. Can be used more than once. Fails when FILE does not exist. |
| `-o=DELIM`<br>`--open=DELIM` | Set the opening delimiter. Default `{{`. |
| `-c=DELIM`<br>`--close=DELIM` | Set the closing delimiter. Default `}}`. |
| `-h`<br>`--help` | Show the help and `MO_VERSION`. |
| `--` | The arguments after this are files, even if they start with `-`. |

`mo` exits with 1 on errors, such as an unknown option, an unbalanced tag, a section that is not closed, or one of the failures turned on above. With `--fail-on-function`, it exits with the function's status.

Errors are written to stderr, most with the template text near the problem:

    $ echo 'Hi {{#name}}there' | mo
    ERROR: Unclosed section: {{#name}}
    ERROR STARTS NEAR: $'{{#name}}there\n'

The whole output is rendered before any of it is written, so after an error nothing is written to stdout. When `mo` is loaded into a script, the `mo` function returns 1 instead, because it runs in a subshell. An error in a template that a function renders with `mo::parse` makes that function fail; see `--fail-on-function`.

A command can only receive exported strings in its environment. To use arrays and functions, load `mo` into your script instead.


Using mo in a script
--------------------

Sourcing the `mo` file defines the `mo` function and its helpers and runs nothing. Then set up your data and call `mo` like the command. The `mo` function runs in a subshell, so it does not change your variables or shell options.

    #!/usr/bin/env bash
    . ./mo   # or: . bpm; bpm::include mo

    ARRAY=(one two "three three three")
    greet() { printf 'Hello'; }   # The output is used as is, newlines too

    mo <<'EOF'
    {{greet}}! The items:
    {{#ARRAY}}
    * {{.}}
    {{/ARRAY}}
    EOF

`libmo` in this repository is the library alone; the `mo` file is `libmo` plus the few lines that run the command. Either one can be sourced. Functions and variables are namespaced: `mo` uses functions named `mo::*`, variables named `MO_*`, and local variables named `mo[A-Z]*`. `mo` and `mo::parse` are public; the other functions may change. See [API.md](API.md).

Inside a function called from a template, `mo::parse` renders a string with the current delimiters:

    mo::parse result "Hello, {{username}}"
    echo -n "$result"


Templates
---------

`mo` supports these Mustache features, plus a few of its own.

| Syntax | Meaning |
|--------|---------|
| `{{name}}` | The value of the variable, or the output of the function `name`. Arrays are joined with commas. |
| `{{#name}}...{{/name}}` | A section. Shown when the value is not empty; repeated for each element of an array (`{{.}}` is the element, `{{@key}}` its index or key). When `name` is a function, the function is called with the section's unrendered content on stdin and its output is used. |
| `{{^name}}...{{/name}}` | An inverted section, shown when the value is empty, unset, or an empty array. |
| `{{! comment }}` | A comment. |
| `{{> file}}` | A partial; see [Partials](#partials). |
| `{{=<% %>=}}` | Change the delimiters. |
| `{{{name}}}`, `{{&name}}` | Same as `{{name}}`; see below for what braces do. `mo` never HTML-escapes. |
| `{{name.key}}` | An element of an indexed or associative array, such as `{{list.0}}` or `{{config.host}}`. Keys may contain dots. A name with an empty key, such as `{{list.}}`, is unset. |
| `{{@key}}` | The index or key of the current element in a loop. |
| `{{func arg1 'arg2'}}` | Call a function with arguments; see [Functions](#functions). |

Lines that only hold a section, inverted section, comment, partial or delimiter tag, plus whitespace, are removed from the output, as the Mustache spec says.


### Names, values, parentheses and braces

Inside a tag, a bare word is a name to look up, `'single quoted'` text is a value, and `"double quoted"` text is a value with these escapes: `\"`, `\b`, `\e`, `\f`, `\n`, `\r`, `\t`, `\v` (any other `\x` gives `x`). Several parts are joined together.

Parentheses compute a name: the parts are looked up, joined, and the result is used as a name. Braces compute a value: the parts are looked up and joined, and the result is used as is. This works in sections too.

```bash
var=abc
user=admin
admin=Administrator
u=user
abc=([0]=zero [1]=one [2]=two)
declare -A URL=([a]=A1 [b]=B1)
KEYS=(a b)
```

| Template | Output | Notes |
|----------|--------|-------|
| `{{var}}` | `abc` | |
| `{{var u}}` | `abcuser` | Joined |
| `{{'var'}}` | `var` | A value |
| `{{"a\tb"}}` | `a	b` | A value with a tab |
| `{{{u}}}` | `user` | The value of `u` |
| `{{(u)}}` | `admin` | The value of `u` used as a name, `{{user}}` |
| `{{(var '.1')}}` | `one` | `{{abc.1}}` |
| `{{#KEYS}}{{("URL." .)}} {{/KEYS}}` | `A1 B1 ` | `{{URL.a}}`, then `{{URL.b}}` |
| `{{#KEYS}}{{#("URL." .)}}[{{.}}]{{/("URL." .)}}{{/KEYS}}` | `[A1][B1]` | A section with a computed name; `{{.}}` is its value |

A section with a computed name uses the computed name: it loops when the name is an array, calls the function when it is a function, and otherwise is shown when the value is not empty. The closing tag repeats the opening tag's text.


### Functions

A function named in a tag is called in a subshell and its output is used, so it can not change variables for the rest of the template. Its output is not rendered again; call `mo::parse` in the function to do that.

Arguments in the tag are evaluated like the parts above, so `{{myfunc 'foo' name}}` passes the text `foo` and the value of `name`. They are in the `MO_FUNCTION_ARGS` array. With `--allow-function-arguments` (or `MO_ALLOW_FUNCTION_ARGUMENTS`), they are also passed as `$1`, `$2` and so on; this is off by default because the arguments come from the template. Functions run with `set -eEu -o pipefail`, as `mo` does, so use `${1-}` for arguments that may be missing.

```bash
myfunc() {
    echo "${MO_FUNCTION_ARGS[0]}, ${MO_FUNCTION_ARGS[1]}"   # always works
    echo "${1-}, ${2-}"                                     # needs --allow-function-arguments
}
```


### Partials

`{{> file}}` renders another template file in place, indented like the tag when the tag is alone on its line. The file name is relative to the directory of the file that has the tag. For a template read from stdin, that is the current directory. Files named on the command line are loaded the same way, so their partials are found next to them.

    templates/page       contains {{> parts/header}}
    templates/parts/header  contains {{> logo}}, which loads templates/parts/logo

A missing partial is an empty string, or an error with `--fail-on-file`.


Environment variables
---------------------

| Variable | Description |
|----------|-------------|
| `MO_ALLOW_FUNCTION_ARGUMENTS` | When not empty, functions also get their arguments as `$1`, `$2` and so on. |
| `MO_DEBUG` | When not empty, write debug information to stderr. |
| `MO_FAIL_ON_FILE` | When not empty, fail when a file or partial does not exist. |
| `MO_FAIL_ON_FUNCTION` | When not empty, fail when a function returns a non-zero status. |
| `MO_FAIL_ON_UNSET` | When not empty, fail when a variable is not set. |
| `MO_FALSE_IS_EMPTY` | When not empty, the string "false" is empty in sections. |
| `MO_FUNCTION_ARGS` | Set for functions: the arguments from the tag. |
| `MO_VERSION` | The version of `mo` that is loaded. |

These are used by `mo` while rendering; functions may read them: `MO_CURRENT` (the name `{{.}}` refers to), `MO_OPEN_DELIMITER`, `MO_CLOSE_DELIMITER` and their `_DEFAULT` values, `MO_PARSED`, `MO_UNPARSED`, `MO_STANDALONE_CONTENT` and `MO_ORIGINAL_COMMAND` (the file that `--help` is read from).


Bash 3.2 and other limits
-------------------------

* Bash 3.2, the version that macOS ships, has no associative arrays, so `{{name.key}}` only works with indexed arrays there. Everything else works on Bash 3.2.
* Bash has no nested data: values are strings, and arrays hold strings.
* There is no top-level object, so `{{.}}` only means something inside a section.
* No HTML escaping; [Parents](https://mustache.github.io/mustache.5.html#Parents) and dynamic names from the newer Mustache spec are not supported.
* Functions run in a subshell, so a function can not keep state between calls.
* `mo` needs `cat` and `dirname`, besides Bash.

`run-spec` runs the official [Mustache spec](https://github.com/mustache/spec); `run-spec.js` lists the spec tests that are skipped or changed for these reasons.


Security
--------

Versions before 4.0.0 could run array indexes from a template as code; see the [security advisory](https://github.com/tests-always-included/mo/security/advisories/GHSA-9jcx-x4jr-8vhc). Render templates that you trust. Template text is not run as code, but a template can read any variable in the environment, call any shell function that is defined (with `--allow-function-arguments`, with arguments it chooses), and include any file the user can read as a partial, such as `{{> /etc/passwd}}`. `--source=FILE` runs FILE as Bash. Run `mo` in a clean environment (`env -i`) when the data should be limited.


Changes in 4.1.0
----------------

* A section that is not closed, such as `{{#name}}` with no `{{/name}}`, is an error. This was never valid Mustache; before, the template was rendered as if the section ended at the end of the template.
* A closing tag that does not match shows the tag that was expected, such as `Unbalanced closing tag, expected: {{/name}}`.
* Delimiters can be changed inside a section. Before, a section with `{{=<% %>=}}` inside it failed with "Unbalanced close tag".


Upgrading from 3.x
------------------

* A section with a computed name, such as `{{#("URL." key)}}`, now uses the computed name. Before, it used the first part of the name literally, so `{{.}}` inside it gave the whole array.
* A name with an empty key, such as `{{list.}}`, is unset (an error with `--fail-not-set`). Before, it was the whole array joined with commas.
* Keys of associative arrays may contain dots: `{{hosts.foo.com}}` and `{{.}}` in a loop give the value of the key `foo.com`. Before, the key was cut at the first dot.
* An array used as a value keeps elements with spaces whole (`one two,three`, not `one,two,three`), and an empty array is empty instead of an error.
* Array indexes from a template are never run as code. Before, a template such as ``{{list.`command`}}`` ran the command when `list` was an array. An index of an indexed array must be a number: `{{list.x}}` is empty instead of using the variable `x` as a number.
* `-f` works as the short form of `--fail-on-file`, as `--help` always said; `-p` still works.
* The Docker image passes its arguments to `mo`, so `docker run IMAGE file` and `docker run IMAGE --help` work.
* bpm installs `sourced` with `mo`; it is only used by the `mo` command.

Running `mo`, sourcing the `mo` file, `bpm::include mo` and the options work as before.


Developing
----------

The library is `libmo`; the `mo` command is built from `src/mo` with [bpm](https://github.com/bpm-rocks/bpm) and is committed, so users do not need bpm.

    bpm install       # Gets sourced, which is built into mo
    bpm run build     # Builds mo from src/mo and libmo
    ./run-tests       # Runs the tests in tests/
    ./run-spec        # Runs the Mustache spec; needs Node.js and git
    ./make-api-doc > API.md   # Needs tomdoc.sh

Please add a test that shows a bug before fixing it, keep the code working on Bash 3.2, and check it with [ShellCheck]. Set `MO_DEBUG=1` to see what the parser does. CI runs the tests on Bash 5 and on Bash 3.2 in Docker.


License
-------

`mo` is licensed under the MIT license with additional non-advertising and acknowledgment clauses: the copyright holders' names may not be used to promote products without permission, and documentation for redistributions must include the acknowledgment given in the license. See [LICENSE.md](LICENSE.md) for the full text.


[Mustache]: https://mustache.github.io/
[ShellCheck]: https://github.com/koalaman/shellcheck
