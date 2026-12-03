
build/perf-cand/src/libtdigest.so:     file format elf64-x86-64


Disassembly of section .init:

Disassembly of section .plt:

Disassembly of section .plt.got:

Disassembly of section .plt.sec:

Disassembly of section .text:

0000000000001b80 <td_quantile>:
    1b80:	endbr64
    1b84:	push   %r15
    1b86:	push   %r14
    1b88:	push   %rbx
    1b89:	mov    %rdi,%rbx
    1b8c:	sub    $0x10,%rsp
    1b90:	movsd  %xmm0,0x8(%rsp)
    1b96:	call   1140 <td_compress@plt>
    1b9b:	movsd  0x8(%rsp),%xmm0
    1ba1:	pxor   %xmm1,%xmm1
    1ba5:	comisd %xmm0,%xmm1
    1ba9:	ja     1ca0 <td_quantile+0x120>
    1baf:	movsd  0x1481(%rip),%xmm7        # 3038 <_fini+0x4ec>
    1bb7:	comisd %xmm7,%xmm0
    1bbb:	ja     1ca0 <td_quantile+0x120>
    1bc1:	mov    0x1c(%rbx),%edx
    1bc4:	test   %edx,%edx
    1bc6:	je     1ca0 <td_quantile+0x120>
    1bcc:	cmp    $0x1,%edx
    1bcf:	je     1d80 <td_quantile+0x200>
    1bd5:	mov    0x30(%rbx),%rax
    1bd9:	pxor   %xmm8,%xmm8
    1bde:	cvtsi2sd %rax,%xmm8
    1be3:	mulsd  %xmm8,%xmm0
    1be8:	comisd %xmm0,%xmm7
    1bec:	ja     1cc0 <td_quantile+0x140>
    1bf2:	mov    0x48(%rbx),%rcx
    1bf6:	pxor   %xmm1,%xmm1
    1bfa:	movsd  0x143d(%rip),%xmm9        # 3040 <_fini+0x4f4>
    1c03:	mov    (%rcx),%rdi
    1c06:	cvtsi2sd %rdi,%xmm1
    1c0b:	comisd %xmm7,%xmm1
    1c0f:	movapd %xmm1,%xmm10
    1c14:	mulsd  %xmm9,%xmm10
    1c19:	jbe    1c26 <td_quantile+0xa6>
    1c1b:	comisd %xmm0,%xmm10
    1c20:	ja     1d90 <td_quantile+0x210>
    1c26:	sub    $0x1,%rax
    1c2a:	pxor   %xmm1,%xmm1
    1c2e:	cvtsi2sd %rax,%xmm1
    1c33:	comisd %xmm1,%xmm0
    1c37:	ja     1ed0 <td_quantile+0x350>
    1c3d:	movslq %edx,%rax
    1c40:	pxor   %xmm2,%xmm2
    1c44:	mov    0x40(%rbx),%r8
    1c48:	cvtsi2sdq -0x8(%rcx,%rax,8),%xmm2
    1c4f:	comisd %xmm7,%xmm2
    1c53:	movsd  -0x8(%r8,%rax,8),%xmm6
    1c5a:	jbe    1cd0 <td_quantile+0x150>
    1c5c:	movapd %xmm2,%xmm4
    1c60:	movapd %xmm8,%xmm3
    1c65:	mulsd  %xmm9,%xmm4
    1c6a:	subsd  %xmm0,%xmm3
    1c6e:	comisd %xmm3,%xmm4
    1c72:	jb     1cd0 <td_quantile+0x150>
    1c74:	subsd  %xmm7,%xmm3
    1c78:	subsd  %xmm7,%xmm4
    1c7c:	movsd  0x10(%rbx),%xmm1
    1c81:	movapd %xmm1,%xmm0
    1c85:	divsd  %xmm4,%xmm3
    1c89:	subsd  %xmm6,%xmm0
    1c8d:	mulsd  %xmm0,%xmm3
    1c91:	subsd  %xmm3,%xmm1
    1c95:	jmp    1ca8 <td_quantile+0x128>
    1c97:	nopw   0x0(%rax,%rax,1)
    1ca0:	movsd  0x13a0(%rip),%xmm1        # 3048 <_fini+0x4fc>
    1ca8:	add    $0x10,%rsp
    1cac:	movapd %xmm1,%xmm0
    1cb0:	pop    %rbx
    1cb1:	pop    %r14
    1cb3:	pop    %r15
    1cb5:	ret
    1cb6:	cs nopw 0x0(%rax,%rax,1)
    1cc0:	movsd  0x8(%rbx),%xmm1
    1cc5:	jmp    1ca8 <td_quantile+0x128>
    1cc7:	nopw   0x0(%rax,%rax,1)
    1cd0:	comisd %xmm7,%xmm0
    1cd4:	lea    -0x1(%rdx),%r10d
    1cd8:	jb     1dc8 <td_quantile+0x248>
    1cde:	movsd  0x136a(%rip),%xmm1        # 3050 <_fini+0x504>
    1ce6:	comisd %xmm0,%xmm1
    1cea:	jbe    1dc8 <td_quantile+0x248>
    1cf0:	movabs $0x20000000000000,%rax
    1cfa:	mov    %rdi,%r11
    1cfd:	xor    %esi,%esi
    1cff:	cmp    %rdi,%rax
    1d02:	jb     1dca <td_quantile+0x24a>
    1d08:	movapd %xmm0,%xmm1
    1d0c:	movsd  0x130c(%rip),%xmm3        # 3020 <_fini+0x4d4>
    1d14:	addsd  %xmm0,%xmm1
    1d18:	comisd %xmm3,%xmm1
    1d1c:	jae    1f29 <td_quantile+0x3a9>
    1d22:	cvttsd2si %xmm1,%rax
    1d27:	mov    %rax,%r15
    1d2a:	xor    %esi,%esi
    1d2c:	jmp    1d60 <td_quantile+0x1e0>
    1d2e:	xchg   %ax,%ax
    1d30:	movabs $0x20000000000000,%r14
    1d3a:	mov    0x8(%rcx,%rsi,8),%r9
    1d3f:	lea    (%r9,%rdi,1),%rax
    1d43:	add    %r11,%rax
    1d46:	mov    %r9,%r11
    1d49:	or     %rax,%r11
    1d4c:	cmp    %r11,%r14
    1d4f:	jb     1d65 <td_quantile+0x1e5>
    1d51:	cmp    %rax,%r15
    1d54:	jb     1d65 <td_quantile+0x1e5>
    1d56:	add    $0x1,%rsi
    1d5a:	mov    %rax,%rdi
    1d5d:	mov    %r9,%r11
    1d60:	cmp    %esi,%r10d
    1d63:	jg     1d30 <td_quantile+0x1b0>
    1d65:	test   %rdi,%rdi
    1d68:	js     1f3f <td_quantile+0x3bf>
    1d6e:	pxor   %xmm10,%xmm10
    1d73:	cvtsi2sd %rdi,%xmm10
    1d78:	mulsd  %xmm9,%xmm10
    1d7d:	jmp    1dca <td_quantile+0x24a>
    1d7f:	nop
    1d80:	mov    0x40(%rbx),%rax
    1d84:	movsd  (%rax),%xmm1
    1d88:	jmp    1ca8 <td_quantile+0x128>
    1d8d:	nopl   (%rax)
    1d90:	movapd %xmm0,%xmm1
    1d94:	movapd %xmm10,%xmm2
    1d99:	mov    0x40(%rbx),%rax
    1d9d:	movsd  0x8(%rbx),%xmm3
    1da2:	subsd  %xmm7,%xmm1
    1da6:	subsd  %xmm7,%xmm2
    1daa:	movsd  (%rax),%xmm0
    1dae:	divsd  %xmm2,%xmm1
    1db2:	subsd  %xmm3,%xmm0
    1db6:	mulsd  %xmm0,%xmm1
    1dba:	addsd  %xmm3,%xmm1
    1dbe:	jmp    1ca8 <td_quantile+0x128>
    1dc3:	nopl   0x0(%rax,%rax,1)
    1dc8:	xor    %esi,%esi
    1dca:	cmp    %r10d,%esi
    1dcd:	jge    1ee0 <td_quantile+0x360>
    1dd3:	sub    $0x2,%edx
    1dd6:	movslq %esi,%rdi
    1dd9:	pxor   %xmm3,%xmm3
    1ddd:	sub    %esi,%edx
    1ddf:	lea    0x8(,%rdi,8),%rax
    1de7:	cvtsi2sdq (%rcx,%rdi,8),%xmm3
    1ded:	lea    0x2(%rdi,%rdx,1),%rdx
    1df2:	shl    $0x3,%rdx
    1df6:	jmp    1e0d <td_quantile+0x28d>
    1df8:	nopl   0x0(%rax,%rax,1)
    1e00:	add    $0x8,%rax
    1e04:	cmp    %rax,%rdx
    1e07:	je     1ee0 <td_quantile+0x360>
    1e0d:	movapd %xmm3,%xmm4
    1e11:	pxor   %xmm3,%xmm3
    1e15:	cvtsi2sdq (%rcx,%rax,1),%xmm3
    1e1b:	movapd %xmm10,%xmm5
    1e20:	movapd %xmm4,%xmm1
    1e24:	addsd  %xmm3,%xmm1
    1e28:	mulsd  %xmm9,%xmm1
    1e2d:	addsd  %xmm1,%xmm10
    1e32:	comisd %xmm0,%xmm10
    1e37:	jbe    1e00 <td_quantile+0x280>
    1e39:	ucomisd %xmm7,%xmm4
    1e3d:	movsd  -0x8(%r8,%rax,1),%xmm6
    1e44:	jp     1f20 <td_quantile+0x3a0>
    1e4a:	jne    1f20 <td_quantile+0x3a0>
    1e50:	movapd %xmm0,%xmm2
    1e54:	movapd %xmm6,%xmm1
    1e58:	movapd %xmm9,%xmm4
    1e5d:	subsd  %xmm5,%xmm2
    1e61:	comisd %xmm2,%xmm9
    1e66:	ja     1ca8 <td_quantile+0x128>
    1e6c:	ucomisd %xmm7,%xmm3
    1e70:	movapd %xmm10,%xmm2
    1e75:	movsd  (%r8,%rax,1),%xmm1
    1e7b:	subsd  %xmm0,%xmm2
    1e7f:	jp     1e93 <td_quantile+0x313>
    1e81:	jne    1e93 <td_quantile+0x313>
    1e83:	comisd %xmm2,%xmm9
    1e88:	jae    1ca8 <td_quantile+0x128>
    1e8e:	subsd  %xmm9,%xmm2
    1e93:	subsd  %xmm5,%xmm0
    1e97:	movapd %xmm1,%xmm3
    1e9b:	subsd  %xmm4,%xmm0
    1e9f:	movapd %xmm6,%xmm4
    1ea3:	mulsd  %xmm2,%xmm4
    1ea7:	mulsd  %xmm0,%xmm3
    1eab:	addsd  %xmm4,%xmm3
    1eaf:	addsd  %xmm2,%xmm0
    1eb3:	comisd %xmm6,%xmm1
    1eb7:	divsd  %xmm0,%xmm3
    1ebb:	jb     1f10 <td_quantile+0x390>
    1ebd:	minsd  %xmm1,%xmm3
    1ec1:	maxsd  %xmm3,%xmm6
    1ec5:	movapd %xmm6,%xmm1
    1ec9:	jmp    1ca8 <td_quantile+0x128>
    1ece:	xchg   %ax,%ax
    1ed0:	movsd  0x10(%rbx),%xmm1
    1ed5:	jmp    1ca8 <td_quantile+0x128>
    1eda:	nopw   0x0(%rax,%rax,1)
    1ee0:	mulsd  %xmm9,%xmm2
    1ee5:	subsd  %xmm8,%xmm0
    1eea:	movsd  0x10(%rbx),%xmm1
    1eef:	movapd %xmm6,%xmm4
    1ef3:	subsd  %xmm2,%xmm0
    1ef7:	subsd  %xmm0,%xmm2
    1efb:	mulsd  %xmm0,%xmm4
    1eff:	movapd %xmm2,%xmm3
    1f03:	mulsd  %xmm1,%xmm3
    1f07:	jmp    1eab <td_quantile+0x32b>
    1f09:	nopl   0x0(%rax)
    1f10:	minsd  %xmm6,%xmm3
    1f14:	maxsd  %xmm3,%xmm1
    1f18:	jmp    1ca8 <td_quantile+0x128>
    1f1d:	nopl   (%rax)
    1f20:	pxor   %xmm4,%xmm4
    1f24:	jmp    1e6c <td_quantile+0x2ec>
    1f29:	subsd  %xmm3,%xmm1
    1f2d:	cvttsd2si %xmm1,%rax
    1f32:	btc    $0x3f,%rax
    1f37:	mov    %rax,%r15
    1f3a:	jmp    1d2a <td_quantile+0x1aa>
    1f3f:	mov    %rdi,%rax
    1f42:	and    $0x1,%edi
    1f45:	pxor   %xmm10,%xmm10
    1f4a:	shr    $1,%rax
    1f4d:	or     %rdi,%rax
    1f50:	cvtsi2sd %rax,%xmm10
    1f55:	addsd  %xmm10,%xmm10
    1f5a:	jmp    1d78 <td_quantile+0x1f8>

Disassembly of section .fini:
