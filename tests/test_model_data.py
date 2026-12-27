import re
import unittest
from pathlib import Path


MODEL_PATH = Path(__file__).resolve().parents[1] / "co2_price_investment.gms"
MODEL = MODEL_PATH.read_text(encoding="utf-8")


def parse_table(name):
    match = re.search(
        rf"Table\s+{re.escape(name)}\([^)]*\).*?\n(.*?);", MODEL, re.DOTALL
    )
    if match is None:
        raise AssertionError(f"Missing GAMS table: {name}")

    lines = [line.split() for line in match.group(1).splitlines() if line.strip()]
    columns = lines[0]
    rows = {line[0]: [float(value) for value in line[1:]] for line in lines[1:]}
    if any(len(values) != len(columns) for values in rows.values()):
        raise AssertionError(f"Malformed rows in GAMS table: {name}")
    return columns, rows


class ModelDataTests(unittest.TestCase):
    def test_tables_have_expected_dimensions(self):
        self.assertEqual(len(parse_table("plant")[1]), 5)
        self.assertEqual(len(parse_table("demand")[1]), 24)
        self.assertEqual(len(parse_table("wind")[1]), 24)
        self.assertEqual(len(parse_table("line")[1]), 3)

    def test_data_ranges_and_transmission_symmetry(self):
        _, demand = parse_table("demand")
        _, wind = parse_table("wind")
        _, lines = parse_table("line")
        self.assertTrue(all(value > 0 for row in demand.values() for value in row))
        self.assertTrue(
            all(0 <= value <= 1 for row in wind.values() for value in row)
        )
        self.assertEqual(lines["North"][1], lines["Centre"][0])
        self.assertEqual(lines["Centre"][2], lines["South"][1])

    def test_model_keeps_scenarios_and_self_checks(self):
        self.assertRegex(MODEL, r"/\s*Zero\s+0,\s*Medium\s+80,\s*High\s+160\s*/")
        self.assertIn("abort$(regions.modelstat <> 1)", MODEL)
        self.assertIn("execute_unload 'results.gdx'", MODEL)


if __name__ == "__main__":
    unittest.main()
