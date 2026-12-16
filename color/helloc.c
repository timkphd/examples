#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <mpi.h>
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
#ifdef DO_NEW
// MPI_COMM_TYPE_SHARED  - Groups ranks that share memory (same node)
// myid,                 - Key to order ranks within the new communicator
 MPI_Comm_split_type(MPI_COMM_WORLD,MPI_COMM_TYPE_SHARED,myid,MPI_INFO_NULL,&node_comm);
 MPI_Comm_rank( node_comm, &new_id );
 mycolor=myid;
 MPI_Bcast(&mycolor,1,MPI_INT,0,node_comm);
#else
    mycolor=node_color();
    // All tasks on the same node have the same color 
    // so they are in the same communicator
    // myid - Key to order ranks within the new communicator
    MPI_Comm_split(MPI_COMM_WORLD,mycolor,myid,&node_comm);
    MPI_Comm_rank( node_comm, &new_id );
#endif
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

