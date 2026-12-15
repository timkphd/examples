#include <stdio.h>
#include <stdlib.h>
#include <strings.h>
#include <unistd.h>
#include <mpi.h>
#include <math.h>
int node_color(); 
/************************************************************
node_color returns a unique integer for each node.
Each node gets its own communicator, node_comm based on the 
value mycolor.
************************************************************/
int main(int argc, char **argv,char *envp[])
{
    int myid,numprocs,resultlen;
    int mycolor,new_id,new_nodes;
    int i,k;
    MPI_Comm node_comm;
    char myname[MPI_MAX_PROCESSOR_NAME] ;
    
    MPI_Init(&argc,&argv);
    MPI_Comm_size(MPI_COMM_WORLD,&numprocs);
    MPI_Comm_rank(MPI_COMM_WORLD,&myid);
    MPI_Get_processor_name(myname,&resultlen); 
/*********/
    mycolor=node_color();
    MPI_Comm_split(MPI_COMM_WORLD,mycolor,myid,&node_comm);
    MPI_Comm_rank( node_comm, &new_id );
    MPI_Comm_size( node_comm, &new_nodes);
    if(myid == 0)printf("%26s%9s%9s%9s%9s\n",
          "myname","myid","numprocs","mycolor","new_id");
    sleep(1);
    printf("%26s %8d %8d %8d %8d\n",myname,myid,numprocs,mycolor,new_id);
    sleep(1);
    for (i=0;i<numprocs;i++) {
	MPI_Barrier(MPI_COMM_WORLD);
	if(new_id < 1 && i == myid){
		printf("*********  Hello from %s %d %d %d %d %d\n",myname,myid,numprocs,mycolor,new_id,new_nodes);
#ifdef DO_ENV
		k=0;
		while(envp[k]) {
			printf("%s\n",envp[k]);
			k++;
		}
#endif
	}
    }
    MPI_Finalize();
}

