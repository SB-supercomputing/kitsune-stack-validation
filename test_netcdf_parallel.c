#include <netcdf.h>
#include <netcdf_par.h>
#include "test_common.h"
#define NC(call) do { int s=(call); check(s==NC_NOERR,nc_strerror(s)); } while(0)
int main(int argc,char **argv) {
    MPI_Init(&argc,&argv); int rank,size; MPI_Comm_rank(MPI_COMM_WORLD,&rank); MPI_Comm_size(MPI_COMM_WORLD,&size);
    const char *path=argc>1?argv[1]:"parallel.nc";
    int nc,dims[2],var,buf[16]; size_t start[2]={(size_t)rank,0},count[2]={1,16};
    NC(nc_create_par(path,NC_NETCDF4|NC_CLOBBER,MPI_COMM_WORLD,MPI_INFO_NULL,&nc));
    NC(nc_def_dim(nc,"rank",size,&dims[0])); NC(nc_def_dim(nc,"sample",16,&dims[1]));
    NC(nc_def_var(nc,"values",NC_INT,2,dims,&var)); NC(nc_enddef(nc)); NC(nc_var_par_access(nc,var,NC_COLLECTIVE));
    for(int j=0;j<16;j++) buf[j]=rank*16+j;
    NC(nc_put_vara_int(nc,var,start,count,buf)); NC(nc_close(nc));
    NC(nc_open_par(path,NC_NOWRITE,MPI_COMM_WORLD,MPI_INFO_NULL,&nc)); NC(nc_inq_varid(nc,"values",&var)); NC(nc_var_par_access(nc,var,NC_COLLECTIVE));
    int peer=(rank+1)%size; start[0]=peer; for(int j=0;j<16;j++) buf[j]=-1;
    NC(nc_get_vara_int(nc,var,start,count,buf)); NC(nc_close(nc));
    double err=0; for(int j=0;j<16;j++) err=fmax(err,fabs((double)buf[j]-(peer*16+j)));
    int rc=result("Parallel NetCDF-4",err,0); MPI_Finalize(); return rc;
}
