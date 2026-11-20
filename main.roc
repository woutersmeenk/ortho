## A minimal command-line Roc app.
app [main!] { pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst" }

import pf.Stdout

greet : Str -> Str
greet = |name| "Hello, ${name}!"

main! = |_args| {
	Stdout.line!(greet("World"))?
	Ok({})
}

expect greet("Roc") == "Hello, Roc!"
