"""Meaningful boundary, acceptance, configuration and research-contract checks."""
import copy
import io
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

    def test_substantive_pipe_is_preserved_in_block(self):
        self.choices["decisions"]["PROOF_STANDARD"]["text"] = "Compare support | counterevidence"
        self.save_choices()
        core, _, _ = c.render_memory(self.workspace)
        self.assertIn(b"support | counterevidence", core)
        self.assertNotIn(b"support \\| counterevidence", core)

    def test_configuration_pipe_is_still_escaped_in_table(self):
        self.choices["configuration"]["COMMUNITY_NAME"] = "Creators | Together"
        self.save_choices()
        self.assertIn(b"Creators \\| Together", c.render_memory(self.workspace)[0])

    def test_multiline_clause_and_utf8_byte_audit_match_artifact(self):
        key = "DISCIPLINE_AND_DISPUTE_RULE"
        clause = ("Members receive notice and a résumé of the complaint.\n\n"
                  "1. Allow seven days to respond.\n2. Recuse conflicted reviewers.\n\n"
                  "| Situation | Fallback |\n|---|---|\n| No quorum | Record unresolved |")
        self.choices["decisions"][key]["text"] = clause
        self.save_choices()
        core, _, manifest = c.render_memory(self.workspace)
        entry = manifest["decisionClauses"][key]
        self.assertEqual(core[entry["startByte"]:entry["endByte"]], clause.encode("utf-8"))
        self.assertEqual(entry["text"], clause)
        self.assertEqual(entry["sha256"], c.digest(clause.encode("utf-8")))
        self.assertEqual(set(manifest["decisionClauses"]), set(self.choices["decisions"]))
        self.release()

    def test_all_policy_slots_are_unique_standalone_blocks(self):
        core = c.authoring_core(self.template)
        for key in self.choices["decisions"]:
            with self.subTest(key=key):
                self.assertEqual(core.count("{{" + key + "}}"), 1)
                self.assertIn("\n{{" + key + "}}\n", core)

    def test_missing_duplicate_embedded_and_outside_core_slots_fail(self):
        slot = "{{PROOF_STANDARD}}"
        changes = {
            "inlined": self.template.replace(slot, "Already edited clause"),
            "duplicate": self.template.replace(slot, slot + "\n" + slot),
            "embedded": self.template.replace(slot, "Select " + slot),
            "outside": self.template.replace(slot, "").replace(
                "<!-- END CHARTER CORE -->", "<!-- END CHARTER CORE -->\n" + slot),
            "config-missing": self.template.replace("{{COMMUNITY_NAME}}", "Name"),
            "unknown": self.template.replace(slot, "{{UNKNOWN_RULE}}"),
        }
        for name, text in changes.items():
            with self.subTest(name=name):
                (self.workspace / "HANDOFF.md").write_text(text, encoding="utf-8")
                with self.assertRaises(c.Invalid):
                    c.render(self.workspace)

    def test_clause_cannot_inject_article_or_unresolved_parameter(self):
        for text in ("## Article 99. Surprise", "A {{UNRESOLVED}} rule", "TODO decide later"):
            with self.subTest(text=text), self.assertRaises(c.Invalid):
                c.valid_clause(text, "TEST")

    def test_schema_rejects_unknown_keys_and_wrong_clause_type(self):
        schema = c.load_json(c.ROOT / "config/decisions.schema.json")
        for mutate in (
            lambda d: d.update({"unreviewed": True}),
            lambda d: d["decisions"]["PROOF_STANDARD"].update({"typo": "rule"}),
            lambda d: d["decisions"]["PROOF_STANDARD"].update({"text": ["wrong type"]}),
        ):
            choices = copy.deepcopy(self.choices)
            mutate(choices)
            with self.assertRaises(c.Invalid):
                c.validate_schema(choices, schema)

    def test_audit_tampering_is_rejected_even_with_unchanged_artifact_hash(self):
        c.render(self.workspace)
        original = c.load_json(self.workspace / "review/manifest.json")
        key = "PROOF_STANDARD"
        for field, value in (("text", "A different rule"), ("startByte", 0), ("sha256", "0" * 64)):
            with self.subTest(field=field):
                changed = copy.deepcopy(original)
                changed["decisionClauses"][key][field] = value
                c.write_json(self.workspace / "review/manifest.json", changed)
                with self.assertRaises(c.Invalid):
                    c.verify_bundle(self.workspace / "review")
        changed = copy.deepcopy(original)
        del changed["decisionClauses"][key]
        c.write_json(self.workspace / "review/manifest.json", changed)
        with self.assertRaises(c.Invalid):
            c.verify_bundle(self.workspace / "review")

    def test_export_checks_audit_mapping_not_just_clause_presence(self):
        c.render(self.workspace)
        approval = self.approval()
        manifest = c.load_json(self.workspace / "review/manifest.json")
        # Both spans remain valid, but their governance-field identities are swapped.
        ledger = manifest["decisionClauses"]
        first, second = "PROOF_STANDARD", "INCIDENT_DATE_RULE"
        ledger[first], ledger[second] = ledger[second], ledger[first]
        c.write_json(self.workspace / "review/manifest.json", manifest)
        c.verify_bundle(self.workspace / "review")
        c.write_json(self.workspace / "approval.json", approval)
        with self.assertRaises(c.Invalid):
            c.export(self.workspace, self.workspace / "approval.json")

    def test_legacy_bundle_verification_remains_readable(self):
        c.render(self.workspace)
        manifest = c.load_json(self.workspace / "review/manifest.json")
        manifest["formatVersion"] = 1
        del manifest["decisionClauses"]
        c.write_json(self.workspace / "review/manifest.json", manifest)
        self.assertEqual(c.verify_bundle(self.workspace / "review")["formatVersion"], 1)

    def test_workspace_links_resolve_without_changing_core(self):
        import re
        text = c.rebase_workspace_links(self.template, self.workspace)
        self.assertEqual(c.extract(text, "charter"), c.extract(self.template, "charter"))
        self.assertEqual(c.extract(text, "pledge"), c.extract(self.template, "pledge"))
        for target in re.findall(r"\[[^\]]+\]\(([^)]+)\)", text):
            target = target.strip("<>")
            if ":" not in target and not target.startswith("#"):
                self.assertTrue((self.workspace / target.split("#")[0]).is_file(), target)


    def test_rebase_ignores_prose_markers_and_preserves_core_links(self):
        prefix = ("Mention " + c.MARKERS["charter"][0] + " and " +
                  c.MARKERS["charter"][1] + " in prose.\n[Outside](docs/SOURCES.md)\n")
        source = prefix + self.template.replace("# Charter core", "# Charter core\n\n[Inside](docs/SOURCES.md)", 1)
        for encoded in (source, "\ufeff" + source.replace("\n", "\r\n")):
            with self.subTest(crlf="\r" in encoded):
                result = c.rebase_workspace_links(encoded, self.workspace)
                self.assertEqual(c.extract(result, "charter"), c.extract(source, "charter"))
                self.assertEqual(c.extract(result, "pledge"), c.extract(source, "pledge"))
                self.assertNotIn("[Outside](docs/SOURCES.md)", result)

    def test_roster_directly_rejects_two_valid_sized_groups(self):
        self.release()
        config = self.sized_deployment_config(12)
        self.assertEqual(len(config["initialSubgroups"]), 2)
        pledge = "e" * 64
        for member in config["initialMembers"]:
            member["joiningPledgeHash"] = "0x" + pledge
        with self.assertRaisesRegex(c.Invalid, "three founding subgroups"):
            c.validate_roster(config, pledge)

    def test_render_has_adopted_wording_without_drafting_instructions(self):
        core = c.render_memory(self.workspace)[0].decode("utf-8")
        for phrase in ("Value to select before adoption", "Complete every substantive choice",
                       "proposed charter obligation", "Adopt justified retention",
                       "Do not adopt a three/five/seven-leader quorum"):
            self.assertNotIn(phrase, core)
        self.assertIn("| Immutable field | Adopted value |", core)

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

    def test_malformed_rpc_values_return_clean_stop(self):
        self.release()
        c.write_json(self.workspace / "deployment.input.json", self.deployment_config())
        responses = (["0x"], [None], ["not-hex"], ["0x7a69", None], ["0x7a69", "0x"],
                     ["0x7a69", "0x6000", "0x"], ["0x7a69", "0x6000", 6])
        for values in responses:
            with self.subTest(values=values):
                error = io.StringIO()
                with mock.patch.object(c, "rpc_read", side_effect=values), mock.patch("sys.stderr", error):
                    code = c.main(["prepare-deployment", "--workspace", str(self.workspace), "--rpc"])
                self.assertEqual(code, 2)
                self.assertTrue(error.getvalue().startswith("STOP:"))
                self.assertNotIn("Traceback", error.getvalue())

    def sized_deployment_config(self, size):
        config = self.deployment_config()
        # Balance groups so every subgroup is valid, including over-limit fixtures.
        count = (size + 6) // 7
        widths = [size // count + (i < size % count) for i in range(count)]
        members, groups = [], []
        for group_id, width in enumerate(widths, 1):
            groups.append({"leaderMemberId": len(members) + 1, "metadataHash": "0x" + "c" * 64})
            for _ in range(width):
                members.append({"key": "0x" + f"{len(members) + 1:040x}",
                                "subgroupId": group_id, "joiningPledgeHash": None})
        config["initialMembers"], config["initialSubgroups"] = members, groups
        return config

    def test_70_member_profile_accepts_boundary(self):
        self.release()
        config = self.sized_deployment_config(70)
        c.write_json(self.workspace / "deployment.input.json", config)
        self.assertEqual(c.prepare_deployment(self.workspace)["status"], "CONFIG_READY")

    def test_71_and_80_member_rosters_fail_despite_valid_groups(self):
        self.release()
        for size in (71, 80):
            with self.subTest(size=size):
                c.write_json(self.workspace / "deployment.input.json", self.sized_deployment_config(size))
                with self.assertRaisesRegex(c.Invalid, "12-70"):
                    c.prepare_deployment(self.workspace)

    def test_incumbent_successor_is_allowed_with_explicit_warning(self):
        self.release()
        config = self.deployment_config()
        config["successorMemberIds"] = [1, 2, 3]
        c.write_json(self.workspace / "deployment.input.json", config)
        result = c.prepare_deployment(self.workspace)
        self.assertIn("SECRETARY_IN_SUCCESSORS", result["warnings"][0])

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
