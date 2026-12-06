#!/usr/bin/env python3
"""Lists the L("English", "Turkish") texts that have no Spanish or Catalan translation in
HuaSideload/Translations.swift, and translations whose %@ / format specifiers don't match the English text.
Missing texts are not an error: the app shows them in English. Usage: tools/check-translations.py"""
import glob, json, os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'HuaSideload')
SPEC = re.compile(r'%(?:\d+\$)?[-0-9]*[@dXx]')


def parse_literal(s, i):
    """Swift string literal starting at s[i] == '"' -> (text with %@ for each \\( ), index after the closing quote)."""
    i += 1
    out = []
    while True:
        c = s[i]
        if c == '"':
            return ''.join(out), i + 1
        if c == '\\':
            n = s[i + 1]
            if n == '(':
                depth, j = 1, i + 2
                while depth:
                    ch = s[j]
                    if ch == '(':
                        depth += 1
                    elif ch == ')':
                        depth -= 1
                    elif ch == '"':
                        _, j = parse_literal(s, j)
                        continue
                    j += 1
                out.append('%@')
                i = j
                continue
            if n == 'u':
                k = s.index('}', i)
                out.append(chr(int(s[i + 3:k], 16)))
                i = k + 1
                continue
            out.append({'n': '\n', 't': '\t', '"': '"', '\\': '\\', "'": "'", '0': '\0'}[n])
            i += 2
            continue
        out.append(c)
        i += 1


def english_texts():
    texts = {}
    for path in sorted(glob.glob(os.path.join(ROOT, '*.swift'))):
        if path.endswith(('/Localization.swift', '/Translations.swift')):
            continue
        s = open(path, encoding='utf-8').read()
        for m in re.finditer(r'(?<![A-Za-z0-9_.])L\("', s):
            text, _ = parse_literal(s, m.end() - 1)
            texts.setdefault(text, os.path.basename(path))
    return texts


def tables():
    s = open(os.path.join(ROOT, 'Translations.swift'), encoding='utf-8').read()
    result = {}
    for name, body in re.findall(r'static let (\w+): \[String: String\] = \[(.*?)\n    \]', s, re.S):
        result[name] = {}
        for line in body.strip().splitlines():
            key, _, value = line.strip().rstrip(',').partition('": "')
            result[name][json.loads(key + '"')] = json.loads('"' + value)
    return result


def main():
    texts = english_texts()
    problems = 0
    for name, table in tables().items():
        missing = [t for t in texts if t not in table]
        for text in table:
            if text in texts and sorted(SPEC.findall(text)) != sorted(SPEC.findall(table[text])):
                print(f'{name}: placeholders differ: {text!r} -> {table[text]!r}')
                problems += 1
        print(f'{name}: {len(texts) - len(missing)}/{len(texts)} texts translated')
        for text in missing:
            print(f'  missing ({texts[text]}): {json.dumps(text, ensure_ascii=False)}')
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main())
