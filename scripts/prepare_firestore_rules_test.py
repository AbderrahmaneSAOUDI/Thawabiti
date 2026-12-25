#!/usr/bin/env python3
"""Unit tests for prepare_firestore_rules.py using synthetic values only."""

import unittest

from prepare_firestore_rules import render


class PrepareRulesTest(unittest.TestCase):
    def test_replaces_placeholder_with_json_quoted_synthetic_uid(self):
        template = 'return request.auth.uid == __APPROVED_OWNER_UID__;'
        self.assertEqual(
            render(template, 'synthetic-uid-123'),
            'return request.auth.uid == "synthetic-uid-123";',
        )

    def test_rejects_invalid_uid_or_missing_placeholder(self):
        template = 'return request.auth.uid == __APPROVED_OWNER_UID__;'
        for bad in ('', '   ', 'bad uid', 'bad"uid', 'bad/uid', 'a' * 129):
            with self.assertRaises(ValueError):
                render(template, bad)
        with self.assertRaises(ValueError):
            render('rules_version = "2";', 'synthetic-uid-123')


if __name__ == '__main__':
    unittest.main()
