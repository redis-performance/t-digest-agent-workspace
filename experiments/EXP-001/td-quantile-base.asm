
build/perf-base/src/libtdigest.so:     file format elf64-x86-64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .plt.got:

Disassembly of section .plt.sec:

Disassembly of section .text:

0000000000001b80 <td_quantile>:
    1b80:	endbr64
    1b84:	push   %rbx
    1b85:	mov    %rdi,%rbx
    1b88:	sub    $0x10,%rsp
    1b8c:	movsd  %xmm0,0x8(%rsp)
    1b92:	call   1140 <td_compress@plt>
    1b97:	movsd  0x8(%rsp),%xmm0
    1b9d:	pxor   %xmm1,%xmm1
    1ba1:	comisd %xmm0,%xmm1
    1ba5:	ja     1c90 <td_quantile+0x110>
    1bab:	movsd  0x1485(%rip),%xmm7        # 3038 <_fini+0x5ac>
    1bb3:	comisd %xmm7,%xmm0
    1bb7:	ja     1c90 <td_quantile+0x110>
    1bbd:	mov    0x1c(%rbx),%edx
    1bc0:	test   %edx,%edx
    1bc2:	je     1c90 <td_quantile+0x110>
    1bc8:	cmp    $0x1,%edx
    1bcb:	je     1dd0 <td_quantile+0x250>
    1bd1:	mov    0x30(%rbx),%rax
    1bd5:	pxor   %xmm9,%xmm9
    1bda:	cvtsi2sd %rax,%xmm9
    1bdf:	mulsd  %xmm9,%xmm0
    1be4:	comisd %xmm0,%xmm7
    1be8:	ja     1ca8 <td_quantile+0x128>
    1bee:	mov    0x48(%rbx),%rcx
    1bf2:	pxor   %xmm8,%xmm8
    1bf7:	movsd  0x1440(%rip),%xmm10        # 3040 <_fini+0x5b4>
    1c00:	cvtsi2sdq (%rcx),%xmm8
    1c05:	comisd %xmm7,%xmm8
    1c0a:	movapd %xmm8,%xmm2
    1c0f:	mulsd  %xmm10,%xmm2
    1c14:	jbe    1c20 <td_quantile+0xa0>
    1c16:	comisd %xmm0,%xmm2
    1c1a:	ja     1de0 <td_quantile+0x260>
    1c20:	sub    $0x1,%rax
    1c24:	pxor   %xmm1,%xmm1
    1c28:	cvtsi2sd %rax,%xmm1
    1c2d:	comisd %xmm1,%xmm0
    1c31:	ja     1e10 <td_quantile+0x290>
    1c37:	movslq %edx,%rax
    1c3a:	pxor   %xmm5,%xmm5
    1c3e:	mov    0x40(%rbx),%rdi
    1c42:	cvtsi2sdq -0x8(%rcx,%rax,8),%xmm5
    1c49:	comisd %xmm7,%xmm5
    1c4d:	movsd  -0x8(%rdi,%rax,8),%xmm6
    1c53:	jbe    1cb0 <td_quantile+0x130>
    1c55:	movapd %xmm5,%xmm4
    1c59:	movapd %xmm9,%xmm3
    1c5e:	mulsd  %xmm10,%xmm4
    1c63:	subsd  %xmm0,%xmm3
    1c67:	comisd %xmm3,%xmm4
    1c6b:	jb     1cb0 <td_quantile+0x130>
    1c6d:	subsd  %xmm7,%xmm3
    1c71:	subsd  %xmm7,%xmm4
    1c75:	movsd  0x10(%rbx),%xmm1
    1c7a:	movapd %xmm1,%xmm0
    1c7e:	divsd  %xmm4,%xmm3
    1c82:	subsd  %xmm6,%xmm0
    1c86:	mulsd  %xmm0,%xmm3
    1c8a:	subsd  %xmm3,%xmm1
    1c8e:	jmp    1c98 <td_quantile+0x118>
    1c90:	movsd  0x13b0(%rip),%xmm1        # 3048 <_fini+0x5bc>
    1c98:	add    $0x10,%rsp
    1c9c:	movapd %xmm1,%xmm0
    1ca0:	pop    %rbx
    1ca1:	ret
    1ca2:	nopw   0x0(%rax,%rax,1)
    1ca8:	movsd  0x8(%rbx),%xmm1
    1cad:	jmp    1c98 <td_quantile+0x118>
    1caf:	nop
    1cb0:	mov    %edx,%esi
    1cb2:	mov    $0x8,%eax
    1cb7:	shl    $0x3,%rsi
    1cbb:	cmp    $0x1,%edx
    1cbe:	jg     1d0d <td_quantile+0x18d>
    1cc0:	jmp    1e20 <td_quantile+0x2a0>
    1cc5:	nopl   0x0(%rax)
    1cc9:	data16 cs nopw 0x0(%rax,%rax,1)
    1cd4:	data16 cs nopw 0x0(%rax,%rax,1)
    1cdf:	data16 cs nopw 0x0(%rax,%rax,1)
    1cea:	data16 cs nopw 0x0(%rax,%rax,1)
    1cf5:	data16 cs nopw 0x0(%rax,%rax,1)
    1d00:	add    $0x8,%rax
    1d04:	cmp    %rax,%rsi
    1d07:	je     1e20 <td_quantile+0x2a0>
    1d0d:	movapd %xmm8,%xmm3
    1d12:	pxor   %xmm8,%xmm8
    1d17:	cvtsi2sdq (%rcx,%rax,1),%xmm8
    1d1d:	movapd %xmm2,%xmm4
    1d21:	movapd %xmm3,%xmm1
    1d25:	addsd  %xmm8,%xmm1
    1d2a:	mulsd  %xmm10,%xmm1
    1d2f:	addsd  %xmm1,%xmm2
    1d33:	comisd %xmm0,%xmm2
    1d37:	jbe    1d00 <td_quantile+0x180>
    1d39:	ucomisd %xmm7,%xmm3
    1d3d:	movsd  -0x8(%rdi,%rax,1),%xmm5
    1d43:	jp     1e80 <td_quantile+0x300>
    1d49:	jne    1e80 <td_quantile+0x300>
    1d4f:	movapd %xmm0,%xmm3
    1d53:	movapd %xmm5,%xmm1
    1d57:	subsd  %xmm4,%xmm3
    1d5b:	comisd %xmm3,%xmm10
    1d60:	ja     1c98 <td_quantile+0x118>
    1d66:	movapd %xmm10,%xmm3
    1d6b:	ucomisd %xmm7,%xmm8
    1d70:	subsd  %xmm0,%xmm2
    1d74:	movsd  (%rdi,%rax,1),%xmm1
    1d79:	jp     1d8d <td_quantile+0x20d>
    1d7b:	jne    1d8d <td_quantile+0x20d>
    1d7d:	comisd %xmm2,%xmm10
    1d82:	jae    1c98 <td_quantile+0x118>
    1d88:	subsd  %xmm10,%xmm2
    1d8d:	subsd  %xmm4,%xmm0
    1d91:	comisd %xmm5,%xmm1
    1d95:	movapd %xmm5,%xmm4
    1d99:	mulsd  %xmm2,%xmm4
    1d9d:	subsd  %xmm3,%xmm0
    1da1:	movapd %xmm1,%xmm3
    1da5:	mulsd  %xmm0,%xmm3
    1da9:	addsd  %xmm2,%xmm0
    1dad:	addsd  %xmm4,%xmm3
    1db1:	divsd  %xmm0,%xmm3
    1db5:	jb     1e89 <td_quantile+0x309>
    1dbb:	minsd  %xmm1,%xmm3
    1dbf:	maxsd  %xmm3,%xmm5
    1dc3:	movapd %xmm5,%xmm1
    1dc7:	jmp    1c98 <td_quantile+0x118>
    1dcc:	nopl   0x0(%rax)
    1dd0:	mov    0x40(%rbx),%rax
    1dd4:	movsd  (%rax),%xmm1
    1dd8:	jmp    1c98 <td_quantile+0x118>
    1ddd:	nopl   (%rax)
    1de0:	movapd %xmm0,%xmm1
    1de4:	subsd  %xmm7,%xmm2
    1de8:	mov    0x40(%rbx),%rax
    1dec:	movsd  0x8(%rbx),%xmm3
    1df1:	subsd  %xmm7,%xmm1
    1df5:	movsd  (%rax),%xmm0
    1df9:	divsd  %xmm2,%xmm1
    1dfd:	subsd  %xmm3,%xmm0
    1e01:	mulsd  %xmm0,%xmm1
    1e05:	addsd  %xmm3,%xmm1
    1e09:	jmp    1c98 <td_quantile+0x118>
    1e0e:	xchg   %ax,%ax
    1e10:	movsd  0x10(%rbx),%xmm1
    1e15:	jmp    1c98 <td_quantile+0x118>
    1e1a:	nopw   0x0(%rax,%rax,1)
    1e20:	mulsd  %xmm10,%xmm5
    1e25:	subsd  %xmm9,%xmm0
    1e2a:	movsd  0x10(%rbx),%xmm1
    1e2f:	movapd %xmm6,%xmm3
    1e33:	comisd %xmm6,%xmm1
    1e37:	subsd  %xmm5,%xmm0
    1e3b:	subsd  %xmm0,%xmm5
    1e3f:	mulsd  %xmm0,%xmm3
    1e43:	movapd %xmm5,%xmm2
    1e47:	addsd  %xmm5,%xmm0
    1e4b:	mulsd  %xmm1,%xmm2
    1e4f:	addsd  %xmm3,%xmm2
    1e53:	divsd  %xmm0,%xmm2
    1e57:	jb     1e70 <td_quantile+0x2f0>
    1e59:	minsd  %xmm1,%xmm2
    1e5d:	maxsd  %xmm2,%xmm6
    1e61:	movapd %xmm6,%xmm1
    1e65:	jmp    1c98 <td_quantile+0x118>
    1e6a:	nopw   0x0(%rax,%rax,1)
    1e70:	minsd  %xmm6,%xmm2
    1e74:	maxsd  %xmm2,%xmm1
    1e78:	jmp    1c98 <td_quantile+0x118>
    1e7d:	nopl   (%rax)
    1e80:	pxor   %xmm3,%xmm3
    1e84:	jmp    1d6b <td_quantile+0x1eb>
    1e89:	minsd  %xmm5,%xmm3
    1e8d:	maxsd  %xmm3,%xmm1
    1e91:	jmp    1c98 <td_quantile+0x118>

Disassembly of section .fini:
