/* Source: http://www.cix.co.uk/~klockstone/teavect.htm */
#include <stdlib.h>

#define printf(...)

void code(long *v, long *k);

void decode(long *v, long *k);

void tean(long *v, long *k, long N);

//#include <stdio.h>
//#include <stdlib.h>
//#include <stdarg.h>

void
test(void)
{   static long pz[1024], n, m;

    repeat:

    for (n = 1; n < 65; n++)
    {   if (m)
        {   code(pz + n, pz + n + 2);
        }
        else
        {   tean(pz + n, pz + n + 2, n);
        }

        if (n == (n & -n))                         /* if n power of 2 */
        {   printf("\n%3d %8x %8x %8x %8x  %8x %8x",
                    n, pz[n], pz[n + 1], pz[n + 2],
                    pz[n + 3], pz[n + 4], pz[n + 5]);
        }

        long pzn = pz[n];
        pz[n + 6] = pzn;
    }

    for (n = 64; n > 0; n--)
    {   pz[n] = pz[n + 6];

        if (m == 0)
        {   tean(pz + n, pz + n + 2, -n);
        }
        else
        {   decode(pz + n, pz + n + 2);
        }
    }

    n = 1;

    printf("\n%3d %8x %8x %8x %8x  %8x %8x\n",
            n, pz[n], pz[n + 1], pz[n + 2],
            pz[n + 3], pz[n + 4], pz[n + 5]);

    if (m++ == 0)
    {   goto repeat;
    }
}


/* TEA code and decode given below */

void code(long *v, long *k)
{   unsigned long y = v[0],
                  z = v[1],
                  sum = 0,		/* set up */
                  delta = 0x9e3779b9,
                  n = 32,
                  a = k[0],
                  b = k[1],
                  c = k[2],
                  d = k[3];

    while (n-- > 0)			/* basic cycle start */
    {   sum += delta;
        y   += (z << 4) + a ^ z + sum ^ (z >> 5) + b;
        z   += (y << 4) + c ^ y + sum ^ (y >> 5) + d;		/* end cycle */
    }

    v[0] = y;
    v[1] = z;
}


void decode(long *v, long *k)
{   unsigned long n = 32,
                  sum,
                  y = v[0],
                  z = v[1],
                  delta = 0x9e3779b9,
                  a = k[0],
                  b = k[1],
                  c = k[2],
                  d = k[3];

    sum = delta << 5;
						/* start cycle */
    while (n-- > 0)
    {   z   -= (y << 4) + c ^ y + sum ^ (y >> 5) + d;
        y   -= (z << 4) + a ^ z + sum ^ (z >> 5) + b;
        sum -= delta;
    }
						/* end cycle */
    v[0] = y;
    v[1] = z;
}



/* XTEA is a version of slightly improved tea.
   The plain or cypher text is in v[0], v[1].
   The key is in k[n], where n = 0 - 3,
   The number of coding cycles is given by N and
   the number of decoding cycles given by -N     */

void
tean(long *v, long *k, long N)      /* replaces TEA's code and decode */
{   unsigned long y = v[0],
                  z = v[1],
                  DELTA = 0x9e3779b9,
                  limit,
                  sum;

    if (N > 0)                  /* coding */
    {   limit = DELTA * N;
        sum = 0;

        while (sum != limit)
        {   y   += (z << 4 ^ z >> 5) + z ^ sum + k[sum & 3];
            sum += DELTA;
            z   += (y << 4 ^ y >> 5) + y ^ sum + k[sum >> 11 & 3];
        }
    }
    else                          /* decoding */
    {    sum = DELTA * (-N);

         while (sum)
         {   z   -= (y << 4 ^ y >> 5) + y ^ sum + k[sum >> 11 & 3];
             sum -= DELTA;
             y   -= (z << 4 ^ z >> 5) + z ^ sum + k[sum & 3];
         }
    }

    v[0] = y;
    v[1] = z;

    return;
}


int main(int argc, char* argv[]) {
  if (argc != 2) {
    printf("Usage: %s <number of tests>\n", argv[0]);
    return -1;
  }
  int n = atoi(argv[1]);
  for (int i = 0; i < n; i++)
    test();
  return 0;
}
