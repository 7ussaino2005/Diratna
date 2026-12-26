"""Compare Diratna's Sprint 3 source with the team's 25 December Sprint 4 ZIP.

Run with Python 3.9+ from a checkout containing the Sprint 3 baseline:
    python Sprint4-F5-F6/check_f5_f6.py "path/to/Sprint 4.zip"

These are source checks and a decision table for signed-in users. This script
does not run SwiftUI, connect to Firebase or extract files from the ZIP.
"""

import argparse
from itertools import product
from pathlib import Path
from zipfile import BadZipFile, ZipFile


DETAIL = "Diratna/Views/Detail/ItemDetailView.swift"
SESSION = "Diratna/ViewModels/SessionViewModel.swift"
REVIEWS = "Diratna/ViewModels/ReviewsViewModel.swift"
SHEETS = "Diratna/Views/Detail/BookingAndReviewSheets.swift"
BOOKING = "Diratna/ViewModels/BookingViewModel.swift"
RULES = "firestore.rules"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def read_release(archive):
    with ZipFile(archive) as z:
        matches = [k for k in z.namelist() if k.endswith("/" + DETAIL) or k == DETAIL]
        matches = [k for k in matches if not k.startswith("__MACOSX/")]
        require(len(matches) == 1, "Expected one Diratna app in the Sprint 4 ZIP")
        root = matches[0][:-len(DETAIL)]
        return {p: z.read(root + p).decode("utf-8-sig").replace("\r\n", "\n")
                for p in (DETAIL, SESSION, REVIEWS, SHEETS, BOOKING, RULES)}


def before_write(text, method, write):
    start = text.index("func " + method + "(")
    return text[start:text.index(write, start)]


def check_sources(base, release):
    def old(path):
        return (base / path).read_text(encoding="utf-8-sig")

    # Check the source patterns first so the model cannot silently outlive them.
    view = release[DETAIL]
    original = old(DETAIL)
    require("!item.bookable || !(item.isFull || item.hasEnded) }" in original,
            "Unexpected Sprint 3 booking condition. Check the baseline.")
    require("!item.bookable || !(item.isFull || item.hasEnded || session.user?.canAct == false)"
            in view and ".disabled(!canOpen(item))" in view,
            "Check Sprint 4 booking availability in ItemDetailView")
    no_review = "!viewModel.hasReview(by: session.user?.id)"
    require("if " + no_review + " {" in original and "RestrictedNotice(" not in original,
            "Unexpected Sprint 3 review condition. Check the baseline.")
    prompt = view.split("if " + no_review + ", session.user?.canAct == false {", 1)
    require(len(prompt) == 2, "Missing review restriction in ItemDetailView")
    notice, _, button = prompt[1].partition("else if " + no_review + " {")
    require("RestrictedNotice(" in notice and "showReview = true" in button,
            "Check the restricted notice and first-review button")

    for path, method, write, guard in (
        (SESSION, "book", "try await store.book(", "guard user?.canAct == true else"),
        (REVIEWS, "post", "try await store.addReview(", "guard user.canAct else"),
    ):
        require(guard not in before_write(old(path), method, write),
                f"Unexpected existing {method} guard in the baseline")
        require(guard in before_write(release[path], method, write),
                f"Missing account check before {method} writes")
    for collection in ("match /bookings/{bookingId}", "match /reviews/{reviewId}"):
        block = release[RULES].partition(collection)[2]
        create = block.partition("allow create:")[2].partition(";")[0]
        require("&& mayAct()" in create, f"Missing mayAct() in {collection}")
    for path in (SHEETS, BOOKING):
        require(old(path) == release[path], f"Review additional changes in {path}")
    print("Source checks passed: entry conditions, save guards and rule text.")
    print("BookingAndReviewSheets.swift and BookingViewModel.swift are unchanged.")


def compare_decisions():
    # Model the checked expressions. A non-bookable item opens directions.
    changed = []
    for bookable, full, ended, restricted in product((False, True), repeat=4):
        before = not bookable or not (full or ended)
        after = not bookable or not (full or ended or restricted)
        if before != after:
            changed.append((bookable, full, ended, restricted))
    require(changed == [(True, False, False, True)], "Unexpected booking differences")
    print("F5: 1 of 16 combinations changed. A restricted user cannot book an available item.")

    changed = []
    for reviewed, restricted in product((False, True), repeat=2):
        before = "hidden" if reviewed else "write"
        after = "notice" if not reviewed and restricted else before
        if before != after:
            changed.append((reviewed, restricted))
    require(changed == [(False, True)], "Unexpected review differences")
    print("F6: 1 of 4 combinations changed. A notice replaces the first-review button.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release_zip", type=Path, help="Team Sprint 4 ZIP")
    parser.add_argument("--baseline", type=Path, default=Path(__file__).resolve().parent.parent,
                        help="Sprint 3 repository root containing Diratna/ and firestore.rules")
    args = parser.parse_args()
    try:
        check_sources(args.baseline, read_release(args.release_zip))
        compare_decisions()
    except (OSError, BadZipFile, KeyError, ValueError) as error:
        parser.exit(1, f"Comparison stopped: {error}\n")
