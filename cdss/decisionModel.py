"""Assign intervention acuity using the fixed cutoffs in percentile.csv.

Example:
    python decisionModel.py --csv demo.csv

The script prints a JSON list for the Flutter desktop app. Rows below the
25th-percentile cutoff are omitted from that list.
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import sys
from pathlib import Path


ACUITY_ORDER = {"red": 3, "yellow": 2, "blue": 1, "none": 0}
PERCENTILE_HEADERS = {25: "25%", 50: "50%", 75: "75%"}


def _normalize_header(value: str) -> str:
    return "".join(character.casefold() for character in value if character.isalnum())


def _columns(fieldnames: list[str] | None, required: dict[str, set[str]], source: str) -> dict[str, str]:
    if not fieldnames:
        raise ValueError(f"{source} is empty or has no header row.")
    normalized = {_normalize_header(name): name for name in fieldnames if name}
    columns: dict[str, str] = {}
    for field, aliases in required.items():
        match = next((normalized[alias] for alias in aliases if alias in normalized), None)
        if match is None:
            names = ", ".join(sorted(aliases))
            raise ValueError(f"{source} is missing a required column ({names}).")
        columns[field] = match
    return columns


def read_percentiles(path: str | Path) -> dict[str, dict[int, float]]:
    """Read the stable 25th, 50th, and 75th cutoffs for each intervention."""
    reference_path = Path(path)
    try:
        with reference_path.open("r", newline="", encoding="utf-8-sig") as stream:
            reader = csv.DictReader(stream)
            columns = _columns(
                reader.fieldnames,
                {
                    "intervention": {"intervention", "interventionname"},
                    **{f"p{level}": {_normalize_header(header)} for level, header in PERCENTILE_HEADERS.items()},
                },
                reference_path.name,
            )
            result: dict[str, dict[int, float]] = {}
            for line_number, row in enumerate(reader, start=2):
                intervention = (row.get(columns["intervention"]) or "").strip()
                if not intervention:
                    continue
                try:
                    values = {
                        level: float((row.get(columns[f"p{level}"]) or "").strip())
                        for level in PERCENTILE_HEADERS
                    }
                except ValueError as error:
                    raise ValueError(
                        f"{reference_path.name} row {line_number}: invalid percentile value for {intervention!r}."
                    ) from error
                if any(not math.isfinite(value) or not 0 <= value <= 1 for value in values.values()):
                    raise ValueError(
                        f"{reference_path.name} row {line_number}: percentile values for {intervention!r} must be between 0 and 1."
                    )

                # A percentile series must increase. The supplied Airway
                # Management 25% and 50% cells are reversed, so order those
                # cutoffs by value while preserving the 25/50/75 bands.
                cutoffs = dict(zip((25, 50, 75), sorted(values.values())))
                key = intervention.casefold()
                if key in result and result[key] != cutoffs:
                    raise ValueError(
                        f"{reference_path.name} has inconsistent cutoffs for {intervention!r}."
                    )
                result[key] = cutoffs
    except OSError as error:
        raise ValueError(f"Cannot read percentile reference {reference_path}: {error}") from error

    if not result:
        raise ValueError(f"{reference_path.name} has no intervention percentile rows.")
    return result


def read_predictions(path: str | Path) -> list[dict[str, str | float]]:
    """Read one patient/intervention score per CSV row."""
    input_path = Path(path)
    try:
        with input_path.open("r", newline="", encoding="utf-8-sig") as stream:
            reader = csv.DictReader(stream)
            columns = _columns(
                reader.fieldnames,
                {
                    "patient": {"patient", "patientid", "id"},
                    "intervention": {"intervention", "interventionname"},
                    "score": {"predproba", "score", "probability", "predictedprobability"},
                },
                input_path.name,
            )
            predictions: list[dict[str, str | float]] = []
            seen: set[tuple[str, str]] = set()
            for line_number, row in enumerate(reader, start=2):
                patient = (row.get(columns["patient"]) or "").strip()
                intervention = (row.get(columns["intervention"]) or "").strip()
                raw_score = (row.get(columns["score"]) or "").strip()
                if not patient and not intervention and not raw_score:
                    continue
                if not patient or not intervention or not raw_score:
                    raise ValueError(
                        f"{input_path.name} row {line_number}: patient, intervention, and score are required."
                    )
                try:
                    score = float(raw_score)
                except ValueError as error:
                    raise ValueError(
                        f"{input_path.name} row {line_number}: score {raw_score!r} is not numeric."
                    ) from error
                if not math.isfinite(score) or not 0 <= score <= 1:
                    raise ValueError(
                        f"{input_path.name} row {line_number}: score must be between 0 and 1."
                    )
                identity = (patient.casefold(), intervention.casefold())
                if identity in seen:
                    raise ValueError(
                        f"{input_path.name} row {line_number}: duplicate patient/intervention pair."
                    )
                seen.add(identity)
                predictions.append(
                    {"patient": patient, "intervention": intervention, "score": score}
                )
    except OSError as error:
        raise ValueError(f"Cannot read input CSV {input_path}: {error}") from error

    if not predictions:
        raise ValueError(f"{input_path.name} has no patient/intervention rows.")
    return predictions


def acuity_for_score(score: float, cutoffs: dict[int, float]) -> str | None:
    """Return red/yellow/blue above the matching percentile, else no alert."""
    if score > cutoffs[75]:
        return "red"
    if score > cutoffs[50]:
        return "yellow"
    if score > cutoffs[25]:
        return "blue"
    return None


def build_alarms(
    predictions: list[dict[str, str | float]],
    percentiles: dict[str, dict[int, float]],
    *,
    include_below_threshold: bool = False,
) -> list[dict[str, str | float]]:
    alarms: list[dict[str, str | float]] = []
    for record in predictions:
        intervention = str(record["intervention"])
        cutoffs = percentiles.get(intervention.casefold())
        if cutoffs is None:
            raise ValueError(
                f"Intervention {intervention!r} is missing from percentile.csv."
            )
        acuity = acuity_for_score(float(record["score"]), cutoffs)
        if acuity is None and not include_below_threshold:
            continue
        alarms.append(
            {
                "patient": str(record["patient"]),
                "intervention": intervention,
                "score": float(record["score"]),
                "acuity": acuity or "none",
            }
        )
    return sorted(
        alarms,
        key=lambda alarm: (
            -ACUITY_ORDER[str(alarm["acuity"])],
            -float(alarm["score"]),
            str(alarm["patient"]).casefold(),
            str(alarm["intervention"]).casefold(),
        ),
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", required=True, type=Path, help="Patient scores CSV.")
    parser.add_argument(
        "--percentiles",
        type=Path,
        default=Path(__file__).resolve().parent.parent / "percentile.csv",
        help="Reference cutoffs CSV (defaults to percentile.csv in the project root).",
    )
    parser.add_argument(
        "--include-below-threshold",
        action="store_true",
        help="Include below-threshold rows with acuity 'none' for live state updates.",
    )
    args = parser.parse_args()
    try:
        alarms = build_alarms(
            read_predictions(args.csv),
            read_percentiles(args.percentiles),
            include_below_threshold=args.include_below_threshold,
        )
        print(json.dumps(alarms, ensure_ascii=False))
    except (OSError, UnicodeError, ValueError) as error:
        print(json.dumps({"error": str(error)}, ensure_ascii=False), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
