#!/usr/bin/env python3
"""Generate local, production-flavor Firebase resources from Firebase SDK config."""

import argparse
import json
from pathlib import Path
import xml.etree.ElementTree as ET

PROJECT = 'thawabiti-personal'
PACKAGE = 'com.saoudi.thawabiti'
OUTPUT = Path(__file__).resolve().parent.parent / 'app/android/app/src/prod/res/values/firebase_local_config.xml'


def render(config):
    project = config.get('project_info', {})
    clients = [c for c in config.get('client', []) if c.get('client_info', {}).get('android_client_info', {}).get('package_name') == PACKAGE]
    if project.get('project_id') != PROJECT or len(clients) != 1:
        raise ValueError('Unexpected project or Android package')
    client = clients[0]
    keys = client.get('api_key', [])
    if len(keys) != 1:
        raise ValueError('Expected exactly one Android client API key')
    values = {
        'google_app_id': client.get('client_info', {}).get('mobilesdk_app_id'),
        'google_api_key': keys[0].get('current_key'),
        'gcm_defaultSenderId': project.get('project_number'),
        'project_id': project.get('project_id'),
    }
    web_clients = [c.get('client_id') for c in client.get('oauth_client', []) if c.get('client_type') == 3]
    if len(web_clients) > 1:
        raise ValueError('Ambiguous Web OAuth client')
    if web_clients:
        values['default_web_client_id'] = web_clients[0]
    if any(not isinstance(v, str) or not v.strip() for v in values.values()):
        raise ValueError('Incomplete Android Firebase configuration')
    root = ET.Element('resources')
    for name, value in values.items():
        ET.SubElement(root, 'string', {'name': name, 'translatable': 'false'}).text = value
    ET.indent(root)
    return ET.tostring(root, encoding='unicode') + '\n'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('sdk_config', type=Path)
    args = parser.parse_args()
    content = render(json.loads(args.sdk_config.read_text()))
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(content)
    print('Generated ignored production-flavor Android Firebase resources.')


if __name__ == '__main__':
    main()
