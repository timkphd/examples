#!/usr/bin/env python3
toadd="""
    version("3.15.2", sha256="f74e1db0eabd651cd01e4e2a00201bd41866abe74869ab716f9bf33cbbaa0943")
    version("3.15.1", sha256="133d85e118dc32621cda1d9d1d7d9694fe0c5e82bc339a7d528c109fe8b36387")
    version("3.14.10", sha256="9e4996c19ae5a3df31f10c37723661f71d3455d73bd005f79df7098e5cc13192")
    version("3.13.17", sha256="9cb057caa588f122577a5054a22531cd9c23ab6706f1a19bc95a55380a895177")
    version("3.12.15", sha256="de1a241a519e0a3374fea98988d0b52c886743f9d953f23be8269cc7b59c5fab")
    version("3.11.17", sha256="53cdee63ac4bf12387b7b33a53d3b1f8f4941cad73807a7b4fe91bb001ef004a")
    version("3.10.22", sha256="9448b34d16f8e3db0964ac3ed9fb283197747543c2c021f283ffd2c8b7287357")
"""
oldf=open("package.py","r")
lines=oldf.readlines()
oldf.close()
newf=open("package.new","w")

for l in lines:
	newf.write(l)
	if l.find("0BSD") > -1:
		for t in toadd:
			newf.write(t)
newf.close()

