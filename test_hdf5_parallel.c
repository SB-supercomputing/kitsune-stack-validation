#include <hdf5.h>
#include "test_common.h"
#define H(call) check((call)>=0,#call)
int main(int argc,char **argv) {
    MPI_Init(&argc,&argv); int rank,size; MPI_Comm_rank(MPI_COMM_WORLD,&rank); MPI_Comm_size(MPI_COMM_WORLD,&size);
    const char *path=argc>1?argv[1]:"parallel.h5";
    hsize_t dims[2]={(hsize_t)size,16}, count[2]={1,16}, off[2]={(hsize_t)rank,0};
    int buf[16]; for(int j=0;j<16;j++) buf[j]=rank*16+j;
    hid_t fapl=H5Pcreate(H5P_FILE_ACCESS); H(fapl); H(H5Pset_fapl_mpio(fapl,MPI_COMM_WORLD,MPI_INFO_NULL));
    hid_t file=H5Fcreate(path,H5F_ACC_TRUNC,H5P_DEFAULT,fapl); H(file);
    hid_t space=H5Screate_simple(2,dims,NULL); H(space);
    hid_t ds=H5Dcreate2(file,"values",H5T_STD_I32LE,space,H5P_DEFAULT,H5P_DEFAULT,H5P_DEFAULT); H(ds);
    hid_t mem=H5Screate_simple(2,count,NULL); H(mem);
    hid_t dxpl=H5Pcreate(H5P_DATASET_XFER); H(dxpl); H(H5Pset_dxpl_mpio(dxpl,H5FD_MPIO_COLLECTIVE));
    H(H5Sselect_hyperslab(space,H5S_SELECT_SET,off,NULL,count,NULL));
    H(H5Dwrite(ds,H5T_NATIVE_INT,mem,space,dxpl,buf));
    H5D_mpio_actual_io_mode_t mode; H(H5Pget_mpio_actual_io_mode(dxpl,&mode));
    if(!rank) printf("HDF5 actual write I/O mode: %d\n",(int)mode);
    check(mode==H5D_MPIO_CONTIGUOUS_COLLECTIVE,"HDF5 write did not use contiguous collective I/O");
    H(H5Dclose(ds)); H(H5Sclose(space)); H(H5Fclose(file));
    file=H5Fopen(path,H5F_ACC_RDONLY,fapl); H(file); ds=H5Dopen2(file,"values",H5P_DEFAULT); H(ds); space=H5Dget_space(ds); H(space);
    int peer=(rank+1)%size; off[0]=peer; H(H5Sselect_hyperslab(space,H5S_SELECT_SET,off,NULL,count,NULL));
    for(int j=0;j<16;j++) buf[j]=-1;
    H(H5Dread(ds,H5T_NATIVE_INT,mem,space,dxpl,buf));
    H(H5Pget_mpio_actual_io_mode(dxpl,&mode)); check(mode==H5D_MPIO_CONTIGUOUS_COLLECTIVE,"HDF5 read did not use contiguous collective I/O");
    double err=0; for(int j=0;j<16;j++) err=fmax(err,fabs((double)buf[j]-(peer*16+j)));
    H(H5Dclose(ds)); H(H5Sclose(space)); H(H5Sclose(mem)); H(H5Pclose(dxpl)); H(H5Fclose(file)); H(H5Pclose(fapl));
    int rc=result("Parallel HDF5",err,0); MPI_Finalize(); return rc;
}
