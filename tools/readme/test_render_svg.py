import unittest
import xml.etree.ElementTree as ET

from render_svg import render


class RenderSvgTest(unittest.TestCase):
    def test_preserves_colors_styles_and_escaped_text(self):
        svg = render('\x1b[1;38;2;220;0;0m<assert & "value">\x1b[0m\n'
                     '\x1b[48;2;220;0;0mUSING FOCUS:\x1b[0m\n')
        root = ET.fromstring(svg)
        text = "".join(root.itertext()).replace("\u00a0", " ")
        self.assertIn('<assert & "value">', text)
        self.assertIn('fill: #dc0000', svg)
        self.assertIn('font-weight: bold', svg)
        self.assertTrue(any(node.get('fill') == '#dc0000'
                            for node in root.iter('{http://www.w3.org/2000/svg}rect')))
        self.assertNotIn('\x1b', svg)
        self.assertNotIn('@font-face', svg)
        self.assertNotIn('href=', svg)

    def test_long_lines_expand_without_losing_text(self):
        line = 'x' * 200 + ' END'
        root = ET.fromstring(render(line))
        self.assertGreater(int(root.get('width')), 800)
        self.assertIn(line, ''.join(root.itertext()).replace('\u00a0', ' '))

    def test_tall_output_keeps_last_line_and_unicode(self):
        short = ET.fromstring(render('✓ ┏ ┗ µ\n'))
        tall = ET.fromstring(render('line\n' * 100 + '✓ ┏ ┗ µ'))
        self.assertGreater(int(tall.get('height')), int(short.get('height')) * 10)
        self.assertIn('✓ ┏ ┗ µ', ''.join(tall.itertext()).replace('\u00a0', ' '))

    def test_tabs_are_expanded_after_removing_ansi_codes(self):
        svg = render('\x1b[31mx\x1b[0m\tend\n')
        text = ''.join(ET.fromstring(svg).itertext()).replace('\u00a0', ' ')
        self.assertIn('x' + ' ' * 7 + 'end', text)

    def test_output_is_deterministic_and_empty_input_is_valid(self):
        self.assertEqual(render('hello\n'), render('hello\n'))
        root = ET.fromstring(render(''))
        self.assertEqual(int(root.get('width')), 800)
        self.assertGreater(int(root.get('height')), 0)


if __name__ == '__main__':
    unittest.main()
