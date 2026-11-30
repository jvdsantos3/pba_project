#!/usr/bin/env bash
# The opening scene (Professor Carvalho) is fully translated: every line, the speaker, the boy/girl question,
# the name-entry title and keys.
source "$(dirname "$0")/env.sh"
out="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/oak_harness.tscn 2>&1 | grep '^OAK ')"
expect=(
"Olá! Bem-vindo ao mundo de POKéMON! | PROFESSOR CARVALHO"
"Meu nome é CARVALHO. As pessoas me chamam de PROFESSOR POKéMON. | PROFESSOR CARVALHO"
"Este mundo é habitado, de ponta a ponta, por criaturas chamadas POKéMON. | PROFESSOR CARVALHO"
"Este é o meu neto. Ele é o seu rival / desde que você era um bebê. | PROFESSOR CARVALHO"
"…Hã, qual é o nome dele? | PROFESSOR CARVALHO"
"Um mundo de sonhos e aventuras com POKéMON espera por você! Vamos lá! | PROFESSOR CARVALHO"
"RED! A sua própria lenda POKéMON está prestes a começar! | PROFESSOR CARVALHO"
"GENDER | Você é um menino? Ou uma menina? | MENINO | MENINA"
"NAME | SEU NOME? | APAG ESPAÇO FIM"
)
fail=0
for e in "${expect[@]}"; do echo "$out" | grep -qxF "OAK $e" || { echo "  missing: $e"; fail=1; }
done
[ $fail -eq 0 ] && echo "PASS oak-text: ${#expect[@]} lines of the opening scene are in Portuguese" || { echo "FAIL oak-text"; echo "$out"; exit 1; }
