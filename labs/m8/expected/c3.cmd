kubectl patch deployment vote --type=json -p '[{"op":"add","path":"/metadata/annotations/team","value":"web"}]'
