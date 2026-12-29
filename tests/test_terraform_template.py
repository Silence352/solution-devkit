"""Regression checks for the DevKit RFS template checker."""

from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "skills/terraform-development/scripts"))
import check_template


PROVIDER = """
terraform {
  required_providers {
    huaweicloud = {
      source  = "huawei.com/provider/huaweicloud"
      version = ">= 1.0.0"
    }
  }
}
provider "huaweicloud" {
  region = "ap-southeast-3"
}
"""


class TerraformTemplateTest(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)

    def module(self, name, main, variables='variable "label" { type = string }\n'):
        directory = self.root / name
        directory.mkdir()
        (directory / "main.tf").write_text(PROVIDER + main, encoding="utf-8")
        (directory / "variables.tf").write_text(variables, encoding="utf-8")
        return str(directory)

    def check_single(self, module, mode="formal"):
        # Terraform fmt itself is verified separately using the real CLI.
        with patch("subprocess.run", return_value=subprocess.CompletedProcess([], 0)):
            return check_template.check_single(module, mode)

    def test_checks_split_module(self):
        module = self.module("formal", 'output "label" { value = var.label }\n')
        result = self.check_single(module)
        self.assertFalse(result.fails)
        self.assertIn("variables checked: 1", result.passes)

    def test_blocks_rfs_calls_but_ignores_shell_text_and_comments(self):
        module = self.module(
            "formal",
            '''
# Terraform's filesha256("x") is also restricted.
locals {
  keep   = "fileexists(x)"
  reject = base64encode(file("bootstrap.sh"))
  reject_interpolated = "${templatefile("x", {})}"
}
''',
        )
        result = self.check_single(module)
        self.assertEqual(
            result.fails,
            ["RFS prohibits Terraform function file()", "RFS prohibits Terraform function templatefile()"],
        )

    def test_pair_accepts_bootstrap_name_and_detects_other_file_changes(self):
        script = """\nlocals { user_data = "wget '{{%s}}'" }\n"""
        formal = self.module("formal", script % "bootstrap.sh")
        test = self.module("test", script % "userdata_url")
        self.assertFalse(check_template.check_pair(formal, test).fails)

        (Path(test) / "variables.tf").write_text('variable "label" { type = number }\n', encoding="utf-8")
        result = check_template.check_pair(formal, test)
        self.assertTrue(any("variable.label.type" in message for message in result.fails))

    def test_pair_rejects_a_different_formal_placeholder_in_test(self):
        script = """\nlocals { user_data = "wget '{{%s}}'" }\n"""
        formal = self.module("formal", script % "install-formal.sh")
        test = self.module("test", script % "install-test.sh")
        result = check_template.check_pair(formal, test)
        self.assertTrue(any("dual-version violation" in message for message in result.fails))

    def test_rejects_override_in_split_module(self):
        module = self.module("formal", "")
        (Path(module) / "override.tf").touch()
        result = self.check_single(module)
        self.assertTrue(any("without Terraform overrides" in message for message in result.fails))


if __name__ == "__main__":
    unittest.main()
