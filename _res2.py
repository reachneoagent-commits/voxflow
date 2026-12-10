import re,glob
for f in glob.glob('src/i18n/locales/*/translation.json'):
    s=open(f).read()
    if '<<<<<<<' not in s: continue
    def p(m):
        return m.group(2).replace('Handy','Voxflow')
    s=re.sub(r'<<<<<<< HEAD\n(.*?)=======\n(.*?)>>>>>>> [^\n]*\n',p,s,flags=re.S)
    open(f,'w').write(s)
