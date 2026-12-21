import sys, os, plistlib, uuid, json
container, target_id, data_json = sys.argv[1], sys.argv[2], sys.argv[3]
data = json.loads(data_json)
d = os.path.join(container, 'xcshareddata', 'xcbaselines', f'{target_id}.xcbaseline')
os.makedirs(d, exist_ok=True)
info_path = os.path.join(d, 'Info.plist')
dest = '6D2C1E7A-8F21-4B7E-9C55-1A0E2B3C4D5E'
info = {'runDestinationsByUUID': {dest: {
    'localComputer': {
        'busSpeedInMHz': 0, 'cpuCount': 1, 'cpuKind': 'Apple M1 Max', 'cpuSpeedInMHz': 0,
        'logicalCPUCoresPerPackage': 10, 'modelCode': 'MacBookPro18,2',
        'physicalCPUCoresPerPackage': 10, 'platformIdentifier': 'com.apple.platform.macosx'},
    'targetArchitecture': 'arm64',
    'targetDevice': {'modelCode': 'iPhone19,2', 'platformIdentifier': 'com.apple.platform.iphonesimulator'}}}}
with open(info_path, 'wb') as f: plistlib.dump(info, f)
classes = {}
for cls, tests in data.items():
    classes[cls] = {}
    for test, metrics in tests.items():
        classes[cls][test] = {m: {'baselineAverage': v, 'baselineIntegrationDisplayName': 'Local Baseline', 'maxPercentRegression': 15} for m, v in metrics.items()}
with open(os.path.join(d, dest + '.plist'), 'wb') as f: plistlib.dump({'classNames': classes}, f)
print(d)
