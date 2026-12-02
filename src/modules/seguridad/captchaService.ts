import { generarCaptchaDesafio } from "@/shared/lib/security";

export interface CaptchaResultado {
  token: string;
  svg: string;
}

export function generarNuevoCaptcha(): CaptchaResultado {
  const desafio = generarCaptchaDesafio();
  return {
    token: desafio.token,
    svg: desafio.svg,
  };
}
