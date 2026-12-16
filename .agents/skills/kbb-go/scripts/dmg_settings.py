from pathlib import Path
root = Path.cwd()
format = 'UDZO'
filesystem = 'HFS+'
files = [str(root / 'stage/Psykadelia.app')]
symlinks = {'Applications': '/Applications'}
icon_locations = {'Psykadelia.app': (174, 180), 'Applications': (466, 180)}
window_rect = ((210, 145), (640, 380))
background = str(root / 'Install.png')
icon_size = 112
text_size = 14
