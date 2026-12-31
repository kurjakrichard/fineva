#!/usr/bin/env python3
"""Makes the layout of a bank statement PDF shareable, for writing its import.

    python3 tool/anonymize_statement.py ~/kivonat.pdf [--keep szo ...]

Writes kivonat-anonim.txt beside it: every word with its place on the page.
Every digit is 9, every letter x (X), except the words of KEEP (the labels a
statement is printed with) and those given with --keep. Works only on this
computer, sends nothing. Read the result before giving it to anyone.
Needs pdftotext (poppler-utils).
"""
import argparse
import os
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

# Only words that can't be about a person: labels, kinds of transactions.
KEEP = set("""
számla számlaszám számlaszáma számlakivonat bankszámlakivonat kivonat
kivonatszám száma sorszám sorszáma pénzforgalmi jelzőszám iban bic swift
számlatulajdonos ügyfél neve név címe cím devizanem pénznem deviza huf eur
időszak időszaka dátum dátuma kelte könyvelés könyvelési értéknap értéknapja
terhelés terhelések jóváírás jóváírások összeg összege összesen forgalom
forgalmak tranzakció tranzakciók megnevezés megnevezése művelet típusa típus
közlemény közleménye partner kedvezményezett megbízó azonosító azonosítója
hivatkozás hivatkozási referencia bizonylat bizonylatszám egyenleg egyenlege
nyitó záró induló előző havi napi elérhető könyvelt lekötött hitelkeret
kamat kamatok díj díja díjak jutalék illeték tranzakciós költség költségek
havidíj számlavezetési zárlati átutalás átutalása átutalási azonnali bankon
belüli belül belföldi forint csoportos beszedés beszedési megbízás állandó
utalás kártya kártyás bankkártya bankkártyás kártyaszám vásárlás vásárlása
készpénz készpénzfelvét készpénzfelvétel befizetés kifizetés atm pos
internetes érintéses visszatérítés jóváírása terhelése oldal oldalszám
folytatás folytatódik átvitel áthozat lap tétel tételek db ft otp bank nyrt
otpdirekt internetbank mobilbank és a az
""".split())
LETTER = re.compile(r"[^\W\d_]")


def mask(word, keep):
    """word, or with each part of it that isn't in keep masked."""

    def part(match):
        text = match[0]
        if text.lower() in keep:
            return text
        return "".join("X" if c.isupper() else "x" for c in text)

    word = re.sub(r"[^\W\d_]+", part, word)
    # Digits of any script.
    return re.sub(r"\d", "9", word)


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("pdf")
    parser.add_argument("--keep", nargs="*", default=[])
    args = parser.parse_args()
    keep = KEEP | {word.lower() for word in args.keep}

    result = subprocess.run(
        ["pdftotext", "-bbox", args.pdf, "-"], capture_output=True, text=True
    )
    if result.returncode != 0:
        sys.exit(f"pdftotext: {result.stderr.strip()}")
    # Characters XML doesn't allow; the document's title (it can have a name)
    # isn't used.
    xml = re.sub(r"[\x00-\x08\x0b\x0c\x0e-\x1f]", "", result.stdout)
    xml = re.sub(r"<!DOCTYPE[^>]*>", "", xml)
    xml = re.sub(r"<head>.*?</head>", "", xml, flags=re.S)
    space = "{http://www.w3.org/1999/xhtml}"
    out = []
    count = 0
    for number, page in enumerate(ET.fromstring(xml).iter(f"{space}page"), 1):
        out.append(f"== {number}. {page.get('width')} x {page.get('height')}")
        words = sorted(
            (float(w.get("yMin")), float(w.get("xMin")), float(w.get("xMax")),
             float(w.get("yMax")), mask(w.text or "", keep))
            for w in page.iter(f"{space}word")
        )
        count += len(words)
        # A line: the words at about the same height, from the left.
        line, top = [], None
        for word in words + [None]:
            if word is None or (top is not None and word[0] - top > 2):
                line.sort(key=lambda w: w[1])
                if line:
                    out.append(
                        f"y{top:.0f} h{line[0][3] - line[0][0]:.0f}  "
                        + "  ".join(f"{w[1]:.0f}-{w[2]:.0f}:{w[4]}" for w in line)
                    )
                line, top = [], None
            if word is not None:
                top = word[0] if top is None else top
                line.append(word)
    if count == 0:
        sys.exit("There is no text in it: a picture, or a protected file.")
    target = os.path.splitext(args.pdf)[0] + "-anonim.txt"
    with open(target, "w", encoding="utf-8") as file:
        file.write("\n".join(out) + "\n")
    print(f"{target}: {count} words. Read it before giving it to anyone.")


if __name__ == "__main__":
    main()
