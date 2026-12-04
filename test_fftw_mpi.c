#define FFTW_NO_Complex
#include <fftw3-mpi.h>
#include "test_common.h"
int main(int argc,char **argv) {
    MPI_Init(&argc,&argv); fftw_mpi_init();
    const ptrdiff_t n=128; ptrdiff_t rows,start;
    ptrdiff_t alloc=fftw_mpi_local_size_2d(n,n,MPI_COMM_WORLD,&rows,&start);
    fftw_complex *a=fftw_alloc_complex(alloc);
    check(a!=NULL,"FFTW allocation");
    fftw_plan f=fftw_mpi_plan_dft_2d(n,n,a,a,MPI_COMM_WORLD,FFTW_FORWARD,FFTW_ESTIMATE);
    fftw_plan b=fftw_mpi_plan_dft_2d(n,n,a,a,MPI_COMM_WORLD,FFTW_BACKWARD,FFTW_ESTIMATE);
    check(f&&b,"FFTW plan creation");
    const double pi=acos(-1.0);
    for(ptrdiff_t i=0;i<rows;i++) for(ptrdiff_t j=0;j<n;j++) {
        double phase=2*pi*(3*(start+i)+5*j)/n;
        a[i*n+j][0]=cos(phase); a[i*n+j][1]=sin(phase);
    }
    fftw_execute(f); double err=0;
    for(ptrdiff_t i=0;i<rows;i++) for(ptrdiff_t j=0;j<n;j++) {
        double expected=(start+i==3&&j==5)?1:0;
        double e=hypot(a[i*n+j][0]/(n*n)-expected,a[i*n+j][1]/(n*n));
        if(!isfinite(e)) err=HUGE_VAL; else err=fmax(err,e);
    }
    fftw_execute(b);
    for(ptrdiff_t i=0;i<rows;i++) for(ptrdiff_t j=0;j<n;j++) {
        double phase=2*pi*(3*(start+i)+5*j)/n;
        double e=hypot(a[i*n+j][0]/(n*n)-cos(phase),a[i*n+j][1]/(n*n)-sin(phase));
        if(!isfinite(e)) err=HUGE_VAL; else err=fmax(err,e);
    }
    int rc=result("MPI FFTW",err,1e-10);
    fftw_destroy_plan(f); fftw_destroy_plan(b); fftw_free(a); fftw_mpi_cleanup(); MPI_Finalize(); return rc;
}
