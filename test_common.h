#include <mpi.h>
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
static void check(int ok, const char *msg) {
    if (!ok) { int rank; MPI_Comm_rank(MPI_COMM_WORLD,&rank);
        fprintf(stderr,"rank %d: %s\n",rank,msg); MPI_Abort(MPI_COMM_WORLD,1); }
}
static int result(const char *name, double local, double tol) {
    double err; int rank; MPI_Comm_rank(MPI_COMM_WORLD,&rank);
    if (!isfinite(local)) local = HUGE_VAL;
    MPI_Allreduce(&local,&err,1,MPI_DOUBLE,MPI_MAX,MPI_COMM_WORLD);
    if (!rank) printf("%s: max error %.6e; RESULT: %s\n",name,err,err<=tol?"PASSED":"FAILED");
    return err<=tol?0:1;
}
