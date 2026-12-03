use poseidon::poseidon2;
//use dep::std;
mod merkle_tree;
mod testes;

/// Circuito Principal 
fn main(
    // Entradas Privadas (Witness) 
    cpf: Field,
    titulo_eleitor: Field,
    voto_candidato: Field,                  // ID do candidato 
    segredo_eleitor: Field,               // Chave privada do eleitor para o Nullifier
    segredo_cedula: Field,
    merkle_proof: [Field; 20],    // Prova de inclusao (vizinhos na arvore)
    is_left: [bool; 20],          // Direcao da prova (true se o no atual for esquerda)

    // Entradas Publicas (Intance)
    merkle_root: pub Field,       // Raiz oficial da lista de eleitores
    nullifier_hash: pub Field,         // Anulador unico para evitar voto duplo
    voto_compromisso: pub Field,  // Hash publico do voto (para auditoria)
    sessao_id: pub Field             // ID da eleicao/sessao
) {
    // Apenas para debug
    let teste: Field = poseidon2::Poseidon2::hash([1,1],2);
    println(f"Valor do HASH no Noir: {teste}\n");

    // 1. Validar intervalo do voto sem conversao 
    validar_intervalo_voto(voto_candidato);

    // 2. Vincular identidade e segredo a folha registrada
    let identidade_eleitor: Field = poseidon2::Poseidon2::hash([cpf, titulo, segredo_eleitor],3);

    // 3. Verificar a inclusao da identidade completa
    let raiz_calculada: Field = merkle_tree::compute_merkle_root(identidade_eleitor, merkle_proof, is_left);
    println(f"DEBUG: Raiz calculada pelo circuito: {raiz_calculada}\n");
    println(f"DEBUG: Raiz fornecida no Prover.toml: {merkle_root}\n");
    assert(raiz_calculada == merkle_root, "Eleitor nao registrado ou segredo divergente.\n");

    // 4. Derivar o nullifier com o mesmo segredo viculado a folha e a sessao eleitoral
    // O nullifier deve ser gerado: hash(segredo, sessao)
    let nullifier_calculado: Field = poseidon2::Poseidon2::hash([segredo_eleitor, sessao_id], 2);
    println(f"DEBUG: Nullifier calculado pelo circuito: {nullifier_calculado}\n");
    println(f"DEBUG: Nullifier fornecido no Prover.toml: {nullifier}\n");
    assert(nullifier_calculado == nullifier_hash, "Nullifier divergente.\n");

    // 5. Verificar o compromisso da cedula 
    // Utiliza segredo independente do segredo de identidade
    let hash_verificador: Field = poseidon2::Poseidon2::hash([voto_candidato, segredo_cedula], 2);
    println(f"DEBUG: Compromisso de Voto calculado pelo circuito: {hash_verificador}\n");
    println(f"DEBUG: Compromisso de Voto fornecido no Prover.toml: {voto_compromisso}\n");
    assert(hash_verificador == voto_compromisso, "Compromisso da cedula invalido.\n");
}

// Funcoes auxiliares
// Validcao do intervalo do voto
fn validar_intervalo_voto(voto: Field) {
    // Impede valores iguais ou superiores a 2^4.
    // A restricao e aplicada ao Field original.    
    voto.assert_max_bit_size::<4>();

    // Dominio permitido: 1 a 10.
    assert(voto >= 1, "Voto abaixo do intervalo permitido.");
    assert(voto <= 10, "Voto acima do intervalo permitido.");
}

