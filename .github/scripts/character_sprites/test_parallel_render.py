import json
from pathlib import Path
import tempfile
import unittest

from parallel_render import DIRECTIONS, GIB, OUTPUTS, execute, merge_shards, plan


class ParallelRenderTests(unittest.TestCase):
    def test_budget(self):
        for cpus, memory, expected in [(1, 16*GIB, 1), (4, 16*GIB, 2),
                                        (16, 64*GIB, 8), (16, 5*GIB, 1), (8, None, 1)]:
            with self.subTest(cpus=cpus, memory=memory):
                p = plan(cpus, memory)
                self.assertEqual(p["workers"], expected)
                self.assertEqual(sum(p["threads"]), cpus)
                self.assertEqual(sorted(d for group in p["directions"] for d in group),
                                 sorted(DIRECTIONS))
        for n in (1, 2, 4):
            self.assertEqual(plan(4, 16*GIB, n)["threads"], [4//n]*n)
        with self.assertRaises(ValueError):
            plan(4, 8*GIB, 4)
        with self.assertRaises(ValueError):
            plan(2, 16*GIB, 4)

    def test_disjoint_workers(self):
        with tempfile.TemporaryDirectory() as temp:
            render = Path(temp) / "render"
            render.mkdir()
            (render / "prepared.blend").write_bytes(b"blend")
            (render / "manifest.json").write_text("{}")
            def blender(scene, mode, out, flag, *directions, threads):
                self.assertEqual(scene, render / "prepared.blend")
                self.assertEqual(mode, "render")
                self.assertEqual(flag, "--direction")
                self.assertNotEqual(out, render)
                self.assertEqual((out / "manifest.json").read_text(), "{}")
                self.assertEqual(threads, 2)
                for output in OUTPUTS:
                    for direction in directions:
                        path = out / output / direction
                        path.mkdir(parents=True)
                        (path / "sample").write_text(direction)
            execute(blender, render, plan(4, 16*GIB, 2))
            for output in OUTPUTS:
                for direction in DIRECTIONS:
                    self.assertEqual((render / output / direction / "sample").read_text(), direction)
            self.assertEqual(list(Path(temp).iterdir()), [render])

    def test_incomplete_or_overlapping_shard(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            with self.assertRaisesRegex(ValueError, "duplicate"):
                merge_shards(root, [(root, DIRECTIONS), (root, ["S"])])
            with self.assertRaisesRegex(ValueError, "Incomplete"):
                merge_shards(root, [(root, DIRECTIONS)])

    def test_worker_failure_does_not_merge(self):
        with tempfile.TemporaryDirectory() as temp:
            render = Path(temp) / "render"
            render.mkdir()
            (render / "manifest.json").write_text("{}")
            def blender(*args, **kwargs):
                raise RuntimeError("render failed")
            with self.assertRaisesRegex(RuntimeError, "render failed"):
                execute(blender, render, plan(4, 16*GIB, 2))
            self.assertFalse((render / "frames").exists())

    def test_one_worker(self):
        with tempfile.TemporaryDirectory() as temp:
            render = Path(temp)
            calls = []
            execute(lambda *a, **kw: calls.append((a, kw)), render, plan(4, 16*GIB, 1))
            self.assertEqual(calls, [((render / "prepared.blend", "render", render), {"threads": 4})])
