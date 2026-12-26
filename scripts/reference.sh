#!/system/bin/sh
# Generate 16 row-major signed dot products per case on Android.
m=0
while [ "$m" -lt 32 ]; do
 i=0
 while [ "$i" -lt 16 ]; do
  sum=0
  k=0
  while [ "$k" -lt 4 ]; do
   a=$(( (m*37+(i/4*4+k)*17)%256-128 ))
   b=$(( (m*13+(k*4+i%4)*43)%256-128 ))
   sum=$((sum+a*b))
   k=$((k+1))
  done
  echo "$sum"
  i=$((i+1))
 done
 m=$((m+1))
done
