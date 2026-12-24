import unittest
import xml.etree.ElementTree as ET

from configure_firebase_android import OUTPUT, render


def fixture():
    return {'project_info': {'project_id': 'thawabiti-personal', 'project_number': '123'},
            'client': [{'client_info': {'mobilesdk_app_id': 'synthetic', 'android_client_info': {'package_name': 'com.saoudi.thawabiti'}}, 'api_key': [{'current_key': 'synthetic-key'}]}]}


class AndroidConfigTest(unittest.TestCase):
    def test_generated_resources_are_production_only_and_xml_escaped(self):
        config = fixture()
        config['client'][0]['api_key'][0]['current_key'] = 'example<&'
        root = ET.fromstring(render(config))
        self.assertEqual({item.attrib['name']: item.text for item in root}['google_api_key'], 'example<&')
        self.assertIn('/src/prod/', str(OUTPUT))

    def test_wrong_project_package_and_missing_key_fail_closed(self):
        for mutate in (lambda c: c['project_info'].update(project_id='other'),
                       lambda c: c['client'][0]['client_info']['android_client_info'].update(package_name='com.saoudi.thawabiti.integration'),
                       lambda c: c['client'][0].update(api_key=[])):
            config = fixture()
            mutate(config)
            with self.assertRaises(ValueError):
                render(config)

    def test_web_oauth_client_is_optional_but_must_be_unambiguous(self):
        config = fixture()
        config['client'][0]['oauth_client'] = [{'client_type': 3, 'client_id': 'synthetic-oauth'}]
        root = ET.fromstring(render(config))
        self.assertEqual({item.attrib['name']: item.text for item in root}['default_web_client_id'], 'synthetic-oauth')
        config['client'][0]['oauth_client'].append({'client_type': 3, 'client_id': 'other'})
        with self.assertRaises(ValueError):
            render(config)


if __name__ == '__main__':
    unittest.main()
