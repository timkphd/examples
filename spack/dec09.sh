#!/bin/bash
#### We can run this as a slurm script.  The SBATCH lines are a typical
#### header for a slurm script.
#SBATCH --time=2:00:00
#SBATCH --partition=short
#SBATCH --nodes=1
#SBATCH --exclusive

#### Set up a timer if there isn't one
#### The tymer function is in the example repo in the directory tims_tools.
#### This is a simple replacement
if command -v tymer  >/dev/null 2>&1 ;  then 
	true 
else 
tymer () { 	
     # this version requires an output file as an argument   
	  outf=$1
	  shift
	  ntime58=`date +"%a %b %e %H:%M:%S %Z %Y %s.%3N"`
	  nowsecs58=`echo $ntime58 | awk '{print $7}'`
	  if [ -z ${oldsecs58+x} ]; then
	    oldsecs58=$nowsecs58
	  fi
	  dtsec58=`echo "$nowsecs58 - $oldsecs58" | bc -l`
	  oldsecs58=$nowsecs58
	  echo $ntime $dtsec58 $@
	  echo $ntime $dtsec58 $@ >> $outf
	}
fi

#### Get the name of the script we are running
if  echo $SHELL | grep -q  zsh  ; then
 OZMDD=$(realpath ${(%):-%N})
 echo running zsh
else
 OZMDD=$(realpath "${BASH_SOURCE[0]##*/}") ; if [ -f "$OZMDD" ]; then  :  ; else OZMDD=$0; fi
 echo assuming running bash
fi
echo $OZMDD

#### clear spack to start fresh
unset spack

#### Define our BASE directory for spack and the install and
#### remove any old installs from these
export BASE=`pwd`               
dstamp=`date +"%m%d%y_d"`               
rm -rf $BASE/$dstamp spack_$dstamp       
rm -rf $BASE/times    
echo BASE=$BASE

#### Start our timer
tymer $BASE/times start setup

    
#### Here we are grabbing a specific release version of spack.  
#### We don't redownload if we already have it.  The reason we
#### use curl is because wget is not installed by default on macOS.
#### We unpack the tarball and move give the directory a datestamp.
if [ -f  spack-1.2.2.tar.gz ] ; then       
  echo found tarball       
else       
  curl -L  -O https://github.com/spack/spack/releases/download/v1.2.2/spack-1.2.2.tar.gz           
fi
       
tar -xzf spack-1.2.2.tar.gz           
mv spack-1.2.2 spack_$dstamp   

#### We could also get the current develop version via git.  
#### If you do that then the next two line are uncommented and the 
#### above are commented.  
#git clone https://github.com/spack/spack
#mv spack spack_$dstamp 

#### Go to our spack directory.
cd spack_$dstamp             


#### Set a number of variables which effect where things are installed
#### along with the .spack and .cache and tmp directories.  
unset SPACK_ROOT
unset SPACK_USER_CONFIG_PATH
unset SPACK_USER_CACHE_PATH
unset TMPDIR

export SPACK_ROOT=$BASE/$dstamp/install               
export SPACK_USER_CONFIG_PATH=${SPACK_ROOT}/.spack                   
export SPACK_USER_CACHE_PATH=${SPACK_ROOT}/.cache                   
export TMPDIR=$SPACK_ROOT/tmp                   
mkdir -p $TMPDIR          
mkdir -p $SPACK_ROOT             
                
#### Save a compy of our script
cat $OZMDD > $SPACK_ROOT/script     

#### Init spack
. share/spack/setup-env.sh       
if command -v wget >/dev/null 2>&1 ; then
    echo found wget
else
    echo using curl 
    spack config add "config:url_fetch_method:'curl'"
fi
spack bootstrap now

#### Set up the config files so we get both tcl and lmod module files
spack config add "modules:default:enable:[tcl]"                   
spack config add "modules:default:roots:tcl:'$BASE/$dstamp/modules/tcl'"               
spack config add "modules:default:enable:[lmod]"                   
spack config add "modules:default:roots:lmod:'$BASE/$dstamp/modules/lmod'"               
spack config add "config:install_tree:root:'$BASE/$dstamp/install'"        

#### Find some externals
spack external find gmake cmake   autoconf automake  patch   bc    wget
spack external find tar   m4      diffutil findutils         curl  gnuconfig
spack external find xz    pkgconf file     sed       unzip   ed

#### Perl might be broken on some platforms because of missing libraries
#### but we should try the local version first.  There are a few other
#### useful differences between the Linux machine on which I was working
#### and what the Mac wanted. 

if [ "$(uname -s)" = "Darwin" ]; then
  echo on mac
  spack external find perl
  spack external find bzip2
  spack install patch
  export jthreads=4
else
  echo on linux
  spack install perl
  spack install bzip2
  spack install patch
  export jthreads=16
fi



#### This is a hack.  The spack-1.2.2 python recipe does not 3.15.x.
#### We edit the package.py file to add lines for: 3.15.2,
#### 3.15.1, 3.14.10, 3.13.17, 3.12.15, 3.11.17, and 3.10.22.
#### We find the the package.py for python, make a copy, run addlines.py 
#### on it and then copy the new version back to the package directory.
rm -rf package.py
spack info python
pydir=`find $SPACK_USER_CACHE_PATH -name python`
cp $pydir/package.py $pydir/package.py.org
cp $pydir/package.py package.py
$BASE/addlines.py
cp package.new $pydir/package.py
spack info python

#### We are going to loop over many packages, mostly newer versions
#### of python.  If you don't already have it the lmod package gives
#### us modules. Coreutils and util-linux give us updated versions of
#### many common command line tools.  This is especially important on
#### macOS since some utilities are a bit dated.  As mentioned above
#### wget is not installed by default on macOS.  
#### The +tkinter option for the python installed adds the tkinter
#### python module.  This is used in a number by some python GUIs.  If
#### you don't want it you can also skip tk@8.6.11 and the install 
#### will be much quicker.  We install tk separately because the default
#### install was for a different version and it broke for macOS.
#### +freethreading "Removes the Global Interpreter Lock" to enhance
#### python multithreading.


for pack in  "tk@8.6.11" "python +tkinter"            \
             "python +tkinter +freethreading"         \
              wget lmod coreutils util-linux          \
             "python@3.14.10 +tkinter"                \
             "python@3.14.10 +tkinter +freethreading" \
             "python@3.13.17 +tkinter"                \
             "python@3.13.17 +tkinter +freethreading" ; do
  echo +++++++++++++++++++++++++++++++++++++++++++++++++++++++++
  echo $pack
  #### Get info and spec for the package
  spack info $pack  
  spack spec $pack
  #### Time the install.  We use $jthreads threads, set above.
  tymer $BASE/times start $pack
  spack install -j $jthreads $pack
  tymer $BASE/times ended $pack
  echo +++++++++++++++++++++++++++++++++++++++++++++++++++++++++
done

#### With the install of lmod above we now have modules available on out
#### system.  These next lines will show the commands to required to 
#### start using your version of lmod and your new modules.  If you
#### want to use lmod instead of tcl modules switch the comment to the
#### previous line.  
echo RUN THESE COMMANDS TO USE YOU NEW MODULES:
lmodinit=`find $(find $BASE/$dstamp/install/*/lmod* -name "init") -name bash`
echo . $lmodinit
echo module  use $(dirname $(find $BASE/$dstamp/modules/tcl -name lmod))
#echo module use $(dirname $(find $BASE/$dstamp/modules/lmod/* -name lmod))

#### Show thes just for the record.
echo BASE=$BASE
echo dstamp=$dstamp

#### There might be a number of broken "depends" in you module files.
#### These lines will remove them.  There will be a bunch of *org files
#### after the updates.  When you are satisfied the module are working
#### these can be deleted.

if true ; then
pushd $(dirname $(find $BASE/$dstamp/modules/tcl -name lmod))
for f in `ls */*` ; do sed -i.org "s/^depends/## depends/" $f ; done
popd
pushd $(dirname $(find $BASE/$dstamp/modules/lmod/*/Core -name lmod))
for f in `find . -name "*\.lua"` ; do sed -i.org "s/^depends/-- depends/" $f ; done
popd
fi

