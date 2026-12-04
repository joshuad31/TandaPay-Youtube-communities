"""Meaningful boundary, acceptance, configuration and research-contract checks."""
import copy
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from tools import charter as c


class CharterToolsTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.workspace = Path(self.temp.name) / "community"
        self.workspace.mkdir()
        self.template = (c.ROOT / c.TEMPLATE).read_text(encoding="utf-8")
        (self.workspace / "HANDOFF.md").write_text(self.template, encoding="utf-8", newline="\n")
        self.config = {
            "COMMUNITY_NAME": "Synthetic Test Community", "CHARTER_VERSION": "test-1",
            "CHAIN_NAME_AND_CHAIN_ID": "Anvil 31337",
            "TOKEN_SYMBOL_AND_TOKEN_ADDRESS": "TEST 0x" + "a" * 40,
            "COMMUNITY_TIMEZONE": "UTC", "INITIAL_CR_IN_TOKEN_BASE_UNITS": "1000000",
        }
        fields = set(c.all_fields(self.template)) - c.CONFIG_FIELDS - {c.COMPUTED_FIELD}
        self.choices = {
            "formatVersion": 1, "configuration": self.config,
            "adoption_process": "Synthetic fixture only, not actual adoption",
            "decisions": {key: {
                "selection": "custom-test", "text": "Synthetic selected rule for " + key,
                "consequences": "Synthetic consequence discussion",
                "approval_record": "Synthetic acceptance fixture"} for key in fields},
        }
        c.write_json(self.workspace / "decisions.json", self.choices)
        c.write_json(self.workspace / "notebooklm.json", {"url": c.NOTEBOOK})

    def save_choices(self):
        c.write_json(self.workspace / "decisions.json", self.choices)

    def approval(self):
        manifest = c.verify_bundle(self.workspace / "review")
        return {"status": "accepted",
                "artifactHashes": {k: v["sha256"] for k, v in manifest["artifacts"].items()},
                "process": "Synthetic test only", "approvedBy": ["synthetic-founder"],
                "record": "Synthetic fixture, no real community"}

    def release(self):
        c.render(self.workspace)
        approval_path = self.workspace / "approval.json"
        c.write_json(approval_path, self.approval())
        c.export(self.workspace, approval_path)
        return self.workspace / "release"

    def deployment_config(self):
        pledge_hash = c.verify_bundle(self.workspace / "release")["artifacts"]["pledge"]["sha256"]
        addresses = ["0x" + f"{i:040x}" for i in range(1, 13)]
        return {
            "communityName": self.config["COMMUNITY_NAME"], "chain": "local", "chainId": 31337,
            "rpcUrl": "http://127.0.0.1:8545", "explorerUrl": "http://127.0.0.1:8545",
            "tokenAddress": "0x" + "a" * 40, "tokenDecimals": 6, "tokenSymbol": "TEST",
            "timeZone": "UTC", "communityId": "0x" + "b" * 64, "charterHash": None,
            "initialCR": "1000000", "secretary": addresses[0], "advocate": addresses[0],
            "successorMemberIds": [2, 3], "confirmations": 1,
            "initialMembers": [{"key": key, "subgroupId": (i // 4) + 1,
                                "joiningPledgeHash": None} for i, key in enumerate(addresses)],
            "initialSubgroups": [{"leaderMemberId": i, "metadataHash": "0x" + "c" * 64}
                                 for i in (1, 5, 9)],
            "evidenceAdapter": "local-export-community-url", "evidenceUrl": "",
        }

    def test_marker_in_prose_is_not_a_boundary(self):
        source = "Here is " + c.MARKERS["charter"][0] + " mentioned in prose.\n" + self.template
        self.assertEqual(c.extract(source, "charter"), c.extract(self.template, "charter"))

    def test_duplicate_full_marker_rejected(self):
        with self.assertRaises(c.Invalid):
            c.extract(self.template + "\n" + c.MARKERS["charter"][0] + "\n", "charter")

    def test_crlf_and_bom_normalize_without_trimming_interior(self):
        self.assertEqual(c.extract("\ufeff" + self.template.replace("\n", "\r\n"), "pledge"),
                         c.extract(self.template, "pledge"))
        self.assertTrue(c.extract(self.template, "charter").startswith(b"\n"))

    def test_nested_pledge_rejected(self):
        moved = self.template.replace("<!-- END CHARTER CORE -->", "<!-- BEGIN PLEDGE TEXT -->\n<!-- END CHARTER CORE -->")
        with self.assertRaises(c.Invalid):
            c.assert_boundaries(moved)

    def test_live_deadline_table_in_core_rejected(self):
        altered = self.template.replace("<!-- END CHARTER CORE -->", "## Schedule F. BAD\n<!-- END CHARTER CORE -->")
        with self.assertRaises(c.Invalid):
            c.assert_boundaries(altered)

    def test_historical_predecessor_not_a_deployment_source(self):
        old = (c.ROOT / "TANDAPAY-YOUTUBE-CHARTER-CONSOLIDATED-DRAFT.md").read_text(encoding="utf-8")
        with self.assertRaises(c.Invalid):
            c.assert_boundaries(old)

    def test_unselected_decision_rejected(self):
        self.choices["decisions"]["PROOF_STANDARD"]["approval_record"] = None
        self.save_choices()
        with self.assertRaises(c.Invalid):
            c.render(self.workspace)

    def test_internal_forum_is_required_substantive_choice(self):
        del self.choices["decisions"]["INTERNAL_LAW_AND_FORUM_OR_NO_SELECTION"]
        self.save_choices()
        with self.assertRaises(c.Invalid):
            c.render(self.workspace)

    def test_unknown_decision_rejected(self):
        self.choices["decisions"]["EXTRA_UNREVIEWED_RULE"] = {}
        self.save_choices()
        with self.assertRaises(c.Invalid):
            c.render(self.workspace)

    def test_multiline_field_marker_injection_rejected(self):
        self.choices["decisions"]["PROOF_STANDARD"]["text"] = "Chosen\n<!-- END CHARTER CORE -->"
        self.save_choices()
        with self.assertRaises(c.Invalid):
            c.render(self.workspace)

    def test_substantive_pipe_is_escaped(self):
        self.choices["decisions"]["PROOF_STANDARD"]["text"] = "Compare support | counterevidence"
        self.save_choices()
        core, _, _ = c.render_memory(self.workspace)
        self.assertIn(b"support \\| counterevidence", core)

    def test_render_is_deterministic_and_not_approval(self):
        c.render(self.workspace)
        first = (self.workspace / "review/charter.md").read_bytes()
        c.render(self.workspace)
        self.assertEqual(first, (self.workspace / "review/charter.md").read_bytes())
        request = c.load_json(self.workspace / "review/approval.request.json")
        self.assertEqual(request["status"], "pending")

    def test_mutable_deadlines_do_not_change_artifacts(self):
        first = c.render_memory(self.workspace)[2]["artifacts"]
        working = self.template.replace("## Schedule F. External remedies and clocks",
                                        "## Schedule F. External remedies and clocks\nA later source refresh.")
        (self.workspace / "HANDOFF.md").write_text(working, encoding="utf-8")
        self.assertEqual(first, c.render_memory(self.workspace)[2]["artifacts"])

    def test_pledge_edit_changes_pledge_and_charter_hashes(self):
        first = c.render_memory(self.workspace)[2]["artifacts"]
        altered = self.template.replace("<!-- BEGIN PLEDGE TEXT -->", "<!-- BEGIN PLEDGE TEXT -->\nSynthetic new pledge duty.")
        (self.workspace / "HANDOFF.md").write_text(altered, encoding="utf-8")
        second = c.render_memory(self.workspace)[2]["artifacts"]
        self.assertNotEqual(first["pledge"]["sha256"], second["pledge"]["sha256"])
        self.assertNotEqual(first["charter"]["sha256"], second["charter"]["sha256"])

    def test_artifacts_exclude_markers_and_live_table(self):
        c.render(self.workspace)
        manifest = c.verify_bundle(self.workspace / "review")
        charter = (self.workspace / "review/charter.md").read_text(encoding="utf-8")
        self.assertNotIn("## Schedule F.", charter)
        self.assertIn(manifest["artifacts"]["pledge"]["sha256"], charter)

    def test_tampered_artifact_rejected(self):
        c.render(self.workspace)
        with (self.workspace / "review/charter.md").open("ab") as handle:
            handle.write(b"tampering")
        with self.assertRaises(c.Invalid):
            c.verify_bundle(self.workspace / "review")

    def test_pending_acceptance_rejected(self):
        c.render(self.workspace)
        approval = self.approval()
        approval["status"] = "pending"
        c.write_json(self.workspace / "approval.json", approval)
        with self.assertRaises(c.Invalid):
            c.export(self.workspace, self.workspace / "approval.json")

    def test_wrong_acceptance_hash_rejected(self):
        c.render(self.workspace)
        approval = self.approval()
        approval["artifactHashes"]["charter"] = "0" * 64
        c.write_json(self.workspace / "approval.json", approval)
        with self.assertRaises(c.Invalid):
            c.export(self.workspace, self.workspace / "approval.json")

    def test_changed_working_choice_requires_new_review(self):
        c.render(self.workspace)
        approval = self.approval()
        c.write_json(self.workspace / "approval.json", approval)
        self.choices["decisions"]["PROOF_STANDARD"]["text"] = "A different selected standard"
        self.save_choices()
        with self.assertRaises(c.Invalid):
            c.export(self.workspace, self.workspace / "approval.json")

    def test_release_retains_hashes_and_refuses_overwrite(self):
        release = self.release()
        self.assertEqual(c.verify_bundle(release)["status"], "APPROVED_ARTIFACTS")
        with self.assertRaises(c.Invalid):
            c.export(self.workspace, self.workspace / "approval.json")

    def test_workspace_slug_cannot_escape_root(self):
        with self.assertRaises(c.Invalid):
            c.new_workspace("../outside")

    def test_workspace_starts_without_governance_defaults(self):
        root = Path(self.temp.name) / "clone"
        (root / "config").mkdir(parents=True)
        (root / "research").mkdir()
        (root / c.TEMPLATE).write_text(self.template, encoding="utf-8")
        c.write_json(root / "config/deployment-input.example.json", {})
        c.write_json(root / "research/notebooklm.json", {"url": c.NOTEBOOK})
        with mock.patch.object(c, "ROOT", root):
            result = c.new_workspace("founders")
            data = c.load_json(Path(result["workspace"]) / "decisions.json")
            self.assertTrue(all(record["selection"] is None for record in data["decisions"].values()))
            self.assertEqual(len(data["decisions"]), 23)

    def test_runtime_config_bridge_offline_never_calls_network(self):
        self.release()
        config = self.deployment_config()
        c.write_json(self.workspace / "deployment.input.json", config)
        with mock.patch.object(c, "rpc_read") as rpc:
            result = c.prepare_deployment(self.workspace)
            rpc.assert_not_called()
        self.assertFalse(result["networkReadsVerified"])
        actual = c.load_json(result["path"])
        manifest = c.verify_bundle(self.workspace / "release")
        self.assertEqual(actual["charterHash"], "0x" + manifest["artifacts"]["charter"]["sha256"])
        self.assertEqual(actual["corpusUrl"], c.NOTEBOOK)
        self.assertTrue(all(m["joiningPledgeHash"].startswith("0x") for m in actual["initialMembers"]))

    def test_duplicate_founder_rejected(self):
        self.release()
        config = self.deployment_config()
        config["initialMembers"][1]["key"] = config["initialMembers"][0]["key"]
        c.write_json(self.workspace / "deployment.input.json", config)
        with self.assertRaises(c.Invalid):
            c.prepare_deployment(self.workspace)

    def test_leader_cannot_belong_to_wrong_group(self):
        self.release()
        config = self.deployment_config()
        config["initialSubgroups"][1]["leaderMemberId"] = 1
        c.write_json(self.workspace / "deployment.input.json", config)
        with self.assertRaises(c.Invalid):
            c.prepare_deployment(self.workspace)

    def test_empty_or_oversized_group_rejected(self):
        self.release()
        config = self.deployment_config()
        config["initialMembers"][0]["subgroupId"] = 2
        c.write_json(self.workspace / "deployment.input.json", config)
        with self.assertRaises(c.Invalid):
            c.prepare_deployment(self.workspace)

    def test_mismatched_charter_identity_rejected(self):
        self.release()
        config = self.deployment_config()
        config["initialCR"] = "999"
        c.write_json(self.workspace / "deployment.input.json", config)
        with self.assertRaises(c.Invalid):
            c.prepare_deployment(self.workspace)

    def test_bool_chain_id_not_an_integer(self):
        schema = c.load_json(c.ROOT / "runtime/docs/community-config.schema.json")
        self.release()
        config = self.deployment_config()
        config["chainId"] = True
        with self.assertRaises(c.Invalid):
            c.validate_schema(config, schema)

    def test_rpc_chain_mismatch_rejected_without_transactions(self):
        self.release()
        c.write_json(self.workspace / "deployment.input.json", self.deployment_config())
        with mock.patch.object(c, "rpc_read", return_value="0x1"):
            with self.assertRaises(c.Invalid):
                c.prepare_deployment(self.workspace, rpc=True)

    def test_readonly_rpc_check(self):
        self.release()
        c.write_json(self.workspace / "deployment.input.json", self.deployment_config())
        with mock.patch.object(c, "rpc_read", side_effect=["0x7a69", "0x6000", "0x6"]) as rpc:
            result = c.prepare_deployment(self.workspace, rpc=True)
            self.assertEqual([call.args[1] for call in rpc.call_args_list],
                             ["eth_chainId", "eth_getCode", "eth_call"])
            self.assertTrue(result["networkReadsVerified"])

    def research_request(self):
        claim = c.load_json(c.ROOT / "claim-registry/claim.example.json")
        claim_path = self.workspace / "claim.json"
        c.write_json(claim_path, claim)
        target = self.workspace / "research"
        c.claim_pack(claim_path, target)
        return target, c.load_json(target / "request.json")

    def response(self, request):
        return {"formatVersion": 1, "claimId": request["claimId"], "requestHash": request["requestHash"], "researchComplete": True,
                "facts": [{"statement": "Synthetic candidate fact", "tag": "INFERRED",
                           "role": "context", "relevance": "Synthetic direct relevance",
                           "caseFactIds": ["F1"], "questionIds": ["Q1"], "sourceIds": ["S1"]}],
                "counterevidence": "Synthetic alternative explanation, retained",
                "limitations": "Synthetic evidence only; actual source not checked",
                "sources": [{"id": "S1", "title": "Synthetic source",
                             "locator": "Synthetic paragraph", "version": "Synthetic test version",
                             "verification": {"status": "unverified"}}]}

    def test_manual_pack_keeps_exact_notebook_and_case_ids(self):
        target, request = self.research_request()
        self.assertEqual(request["notebookUrl"], c.NOTEBOOK)
        self.assertEqual(len(request["questions"]), 5)
        self.assertIn("ordinary distribution", request["questions"][1]["text"])
        self.assertIn("No API call", (target / "QUESTIONS.md").read_text(encoding="utf-8"))

    def test_unknown_category_rejected(self):
        claim = c.load_json(c.ROOT / "claim-registry/claim.example.json")
        claim["category"] = "C999"
        path = self.workspace / "claim.json"
        c.write_json(path, claim)
        with self.assertRaises(c.Invalid):
            c.claim_pack(path, self.workspace / "bad")

    def test_wrong_claim_response_rejected(self):
        target, request = self.research_request()
        response = self.response(request)
        response["claimId"] = "wrong"
        c.write_json(target / "response.json", response)
        with self.assertRaises(c.Invalid):
            c.render_brief(target / "request.json", target / "response.json", target / "BRIEF.md")

    def test_unverified_citation_and_counterevidence_remain_visible(self):
        target, request = self.research_request()
        c.write_json(target / "response.json", self.response(request))
        c.render_brief(target / "request.json", target / "response.json", target / "BRIEF.md")
        brief = (target / "BRIEF.md").read_text(encoding="utf-8")
        self.assertIn("UNVERIFIED CITATIONS", brief)
        self.assertIn("Synthetic alternative explanation, retained", brief)
        self.assertIn("Not a whitelisting", brief)

    def test_dangling_source_citation_rejected(self):
        target, request = self.research_request()
        response = self.response(request)
        response["facts"][0]["sourceIds"] = ["MISSING"]
        c.write_json(target / "response.json", response)
        with self.assertRaises(c.Invalid):
            c.render_brief(target / "request.json", target / "response.json", target / "BRIEF.md")

    def test_unknown_case_fact_rejected(self):
        target, request = self.research_request()
        response = self.response(request)
        response["facts"][0]["caseFactIds"] = ["MISSING"]
        c.write_json(target / "response.json", response)
        with self.assertRaises(c.Invalid):
            c.render_brief(target / "request.json", target / "response.json", target / "BRIEF.md")

    def test_checked_citation_requires_actual_check_record(self):
        target, request = self.research_request()
        response = self.response(request)
        response["sources"][0]["verification"]["status"] = "checked"
        c.write_json(target / "response.json", response)
        with self.assertRaises(c.Invalid):
            c.render_brief(target / "request.json", target / "response.json", target / "BRIEF.md")

    def test_distilled_brief_cannot_exceed_five_facts(self):
        target, request = self.research_request()
        response = self.response(request)
        response["facts"] *= 6
        c.write_json(target / "response.json", response)
        with self.assertRaises(c.Invalid):
            c.render_brief(target / "request.json", target / "response.json", target / "BRIEF.md")

    def test_private_commentary_outside_core_does_not_change_hash(self):
        first = c.render_memory(self.workspace)[2]["artifacts"]
        with (self.workspace / "HANDOFF.md").open("a", encoding="utf-8") as handle:
            handle.write("\nPrivate adoption working notes, outside artifact.\n")
        self.assertEqual(first, c.render_memory(self.workspace)[2]["artifacts"])

    def test_windows_path_in_core_rejected_but_https_is_allowed(self):
        self.assertTrue(c.all_fields(self.template))
        altered = self.template.replace("<!-- END CHARTER CORE -->",
                                       "Private source C:/Users/person/file.md\n<!-- END CHARTER CORE -->")
        with self.assertRaises(c.Invalid):
            c.assert_boundaries(altered)

    def test_impossible_calendar_date_rejected(self):
        claim = c.load_json(c.ROOT / "claim-registry/claim.example.json")
        claim["incidentDate"] = "2026-02-30"
        target = self.workspace / "claim.json"
        c.write_json(target, claim)
        with self.assertRaises(c.Invalid):
            c.claim_pack(target, self.workspace / "research")

    def test_duplicate_case_fact_ids_rejected(self):
        claim = c.load_json(c.ROOT / "claim-registry/claim.example.json")
        claim["facts"] *= 2
        target = self.workspace / "claim.json"
        c.write_json(target, claim)
        with self.assertRaises(c.Invalid):
            c.claim_pack(target, self.workspace / "research")

    def test_changed_request_same_case_id_rejects_old_response(self):
        target, request = self.research_request()
        c.write_json(target / "response.json", self.response(request))
        request["caseData"]["facts"][0]["text"] = "A materially changed synthetic fact"
        c.write_json(target / "request.json", request)
        with self.assertRaises(c.Invalid):
            c.render_brief(target / "request.json", target / "response.json", target / "BRIEF.md")

    def test_tampered_release_metadata_rejected_by_bridge(self):
        self.release()
        manifest = c.load_json(self.workspace / "release/manifest.json")
        manifest["community"]["COMMUNITY_NAME"] = "Wrong synthetic community"
        c.write_json(self.workspace / "release/manifest.json", manifest)
        c.write_json(self.workspace / "deployment.input.json", self.deployment_config())
        with self.assertRaises(c.Invalid):
            c.prepare_deployment(self.workspace)

    def test_wrong_founder_pledge_rejected(self):
        self.release()
        config = self.deployment_config()
        config["initialMembers"][1]["joiningPledgeHash"] = "0x" + "d" * 64
        c.write_json(self.workspace / "deployment.input.json", config)
        with self.assertRaises(c.Invalid):
            c.prepare_deployment(self.workspace)

    def test_boolean_cannot_satisfy_integer_format_constant(self):
        with self.assertRaises(c.Invalid):
            c.validate_schema(True, {"const": 1})

    def test_zero_community_id_rejected(self):
        self.release()
        config = self.deployment_config()
        config["communityId"] = "0x" + "0" * 64
        c.write_json(self.workspace / "deployment.input.json", config)
        with self.assertRaises(c.Invalid):
            c.prepare_deployment(self.workspace)


if __name__ == "__main__":
    unittest.main()
